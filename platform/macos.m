#import <AppKit/AppKit.h>
#import <ServiceManagement/ServiceManagement.h>
#include <fcntl.h>
#include <stdbool.h>
#include <stdint.h>
#include <unistd.h>

// The entries in the order of the menu. The tag of each one is its position plus 1, which is the
// byte written when it is chosen.
enum { BM_AREA, BM_SCREEN, BM_DELAYED, BM_OPEN_FILE, BM_CLIPBOARD, BM_LOGIN, BM_SETTINGS, BM_QUIT, BM_ENTRIES };

static bool bm_login_enabled(void) {
    return SMAppService.mainAppService.status == SMAppServiceStatusEnabled;
}

@interface BMTray : NSObject <NSMenuDelegate> {
@public
    int out;
    NSStatusItem *item;
    NSMenu *menu;
}
- (void)pick:(NSMenuItem *)sender;
@end

@implementation BMTray
- (void)pick:(NSMenuItem *)sender {
    uint8_t byte = (uint8_t)sender.tag;
    // The pipe does not block: a choice is dropped only if thousands are waiting.
    (void)write(out, &byte, 1);
}

// The tick is asked each time, since the login item can be changed in the system settings.
- (void)menuWillOpen:(NSMenu *)opened {
    @autoreleasepool {
        [opened itemWithTag:BM_LOGIN + 1].state = bm_login_enabled() ? NSControlStateValueOn : NSControlStateValueOff;
    }
}
@end

static BMTray *bm_tray;

static NSString *bm_string(const uint8_t *bytes, size_t len) {
    if (len == 0) return @"";
    return [[NSString alloc] initWithBytes:bytes length:len encoding:NSUTF8StringEncoding];
}

static bool bm_pipe(int ends[2]) {
    if (pipe(ends) != 0) return false;
    for (int i = 0; i < 2; i++) {
        if (fcntl(ends[i], F_SETFL, O_NONBLOCK) != 0 || fcntl(ends[i], F_SETFD, FD_CLOEXEC) != 0) {
            close(ends[0]);
            close(ends[1]);
            return false;
        }
    }
    return true;
}

// A template image: only its alpha counts, and the system tints it.
static NSImage *bm_icon(void) {
    NSImage *image = [NSImage imageWithSize:NSMakeSize(18, 18) flipped:YES drawingHandler:^BOOL(NSRect rect) {
        CGFloat k = rect.size.width / 100;
        NSBezierPath *path = [NSBezierPath bezierPath];
        void (^move)(CGFloat, CGFloat) = ^(CGFloat x, CGFloat y) { [path moveToPoint:NSMakePoint(x * k, y * k)]; };
        void (^line)(CGFloat, CGFloat) = ^(CGFloat x, CGFloat y) { [path lineToPoint:NSMakePoint(x * k, y * k)]; };
        move(52.0, 97.5);
        line(95.5, 96.0);
        line(97.0, 5.0);
        line(46.0, 3.0);
        line(3.0, 6.0);
        line(4.5, 95.0);
        [path closePath];
        move(84.0, 84.0);
        line(16.0, 85.0);
        line(17.0, 46.0);
        line(24.6, 45.9);
        line(33.0, 74.0);
        line(41.5, 45.6);
        line(58.4, 45.4);
        line(67.0, 74.0);
        line(75.7, 45.1);
        line(83.0, 45.0);
        [path closePath];
        path.windingRule = NSWindingRuleEvenOdd;
        [NSColor.blackColor setFill];
        [path fill];
        return YES;
    }];
    image.template = YES;
    image.accessibilityDescription = @"Bitemark";
    return image;
}

static NSMenu *bm_menu(NSArray<NSString *> *titles, BMTray *target) {
    NSMenu *menu = [NSMenu new];
    menu.delegate = target;
    for (NSInteger i = 0; i < BM_ENTRIES; i++) {
        if (i == BM_OPEN_FILE || i == BM_LOGIN || i == BM_QUIT) [menu addItem:NSMenuItem.separatorItem];
        NSString *key = i == BM_SETTINGS ? @"," : i == BM_QUIT ? @"q" : @"";
        NSMenuItem *entry = [menu addItemWithTitle:titles[i] action:@selector(pick:) keyEquivalent:key];
        entry.target = target;
        entry.tag = i + 1;
    }
    return menu;
}

// Makes a shortcut written as in the menus, such as ⇧⌘2 or ⌃⌥F5, the key equivalent of `entry`.
// An empty or unknown text leaves it without one.
static void bm_set_shortcut(NSMenuItem *entry, NSString *shortcut) {
    NSEventModifierFlags modifiers = 0;
    NSMutableString *key = [NSMutableString new];
    for (NSUInteger i = 0; i < shortcut.length; i++) {
        unichar c = [shortcut characterAtIndex:i];
        if (c == 0x2303) modifiers |= NSEventModifierFlagControl;        // ⌃
        else if (c == 0x2325) modifiers |= NSEventModifierFlagOption;    // ⌥
        else if (c == 0x21E7) modifiers |= NSEventModifierFlagShift;     // ⇧
        else if (c == 0x2318) modifiers |= NSEventModifierFlagCommand;   // ⌘
        else [key appendFormat:@"%C", c];
    }
    NSString *equivalent = key.length == 1 ? key.lowercaseString : @"";
    for (int n = 1; n <= 12; n++) {
        if ([key isEqualToString:[NSString stringWithFormat:@"F%d", n]]) {
            equivalent = [NSString stringWithFormat:@"%C", (unichar)(NSF1FunctionKey + n - 1)];
        }
    }
    // Otherwise the system may show another key, one that suits the keyboard layout.
    entry.allowsAutomaticKeyEquivalentLocalization = NO;
    entry.keyEquivalent = equivalent;
    entry.keyEquivalentModifierMask = equivalent.length > 0 ? modifiers : 0;
}

// `titles` is the eight titles, one per line. Returns the descriptor to read the choices from, or -1.
int32_t bm_menu_open(const uint8_t *titles, size_t len) {
    @autoreleasepool {
        NSArray<NSString *> *names = [bm_string(titles, len) componentsSeparatedByString:@"\n"];
        int ends[2];
        if (names.count != BM_ENTRIES || !bm_pipe(ends)) return -1;
        [NSApplication sharedApplication];
        BMTray *tray = [BMTray new];
        tray->out = ends[1];
        tray->menu = bm_menu(names, tray);
        tray->item = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
        tray->item.button.image = bm_icon();
        tray->item.button.accessibilityLabel = @"Bitemark";
        tray->item.menu = tray->menu;
        bm_tray = tray;
        return ends[0];
    }
}

// The next chosen byte, or 0 when there is none.
int32_t bm_menu_read(int32_t fd) {
    uint8_t byte = 0;
    return read(fd, &byte, 1) == 1 ? byte : 0;
}

void bm_menu_update(const uint8_t *shortcut, size_t len, bool login) {
    @autoreleasepool {
        if (bm_tray == nil) return;
        bm_set_shortcut([bm_tray->menu itemWithTag:BM_AREA + 1], bm_string(shortcut, len));
        [bm_tray->menu itemWithTag:BM_LOGIN + 1].state = login ? NSControlStateValueOn : NSControlStateValueOff;
    }
}

void bm_bring_forward(void) {
    @autoreleasepool {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
        // `activate` only asks, and the system may refuse it to an app without a Dock icon.
        [[NSApplication sharedApplication] activateIgnoringOtherApps:YES];
#pragma clang diagnostic pop
    }
}

void bm_tell(const uint8_t *message, size_t len) {
    @autoreleasepool {
        // Without being the active app the alert could open behind the others.
        bm_bring_forward();
        NSAlert *alert = [NSAlert new];
        alert.messageText = bm_string(message, len) ?: @"";
        [alert addButtonWithTitle:@"OK"];
        [alert runModal];
    }
}

bool bm_screen_allowed(void) { return CGPreflightScreenCaptureAccess(); }

void bm_ask_for_screen(void) { (void)CGRequestScreenCaptureAccess(); }

bool bm_login_on(void) {
    @autoreleasepool {
        return bm_login_enabled();
    }
}

// 0 on success, -1 on error.
int32_t bm_set_login(bool on) {
    @autoreleasepool {
        SMAppService *service = SMAppService.mainAppService;
        NSError *error = nil;
        if (!on) return [service unregisterAndReturnError:&error] ? 0 : -1;
        BOOL done = [service registerAndReturnError:&error];
        // Registering can report an error and still leave the request waiting for the user.
        if (service.status == SMAppServiceStatusRequiresApproval) {
            [SMAppService openSystemSettingsLoginItems];
            return 0;
        }
        return done ? 0 : -1;
    }
}
