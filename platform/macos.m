#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>
#import <ServiceManagement/ServiceManagement.h>
#include <crt_externs.h>
#include <errno.h>
#include <fcntl.h>
#include <spawn.h>
#include <stdbool.h>
#include <stdint.h>
#include <sys/socket.h>
#include <sys/wait.h>
#include <unistd.h>

// The entries in the order of the menu. The tag of each one is its position plus 1, which is the
// code queued when it is chosen.
enum { BM_AREA, BM_SCREEN, BM_DELAYED, BM_OPEN_FILE, BM_CLIPBOARD, BM_LOGIN, BM_SETTINGS, BM_QUIT, BM_ENTRIES };

// The codes of the queue of `bm_wait_next`: a choice is its tag, and then come these two.
enum { BM_HOTKEY = BM_ENTRIES + 1, BM_MESSAGE };

static NSMutableArray<NSNumber *> *bm_queue;

static void bm_push(int code) {
    if (bm_queue == nil) bm_queue = [NSMutableArray new];
    // One message is enough: everything there is gets read at once.
    if (code == BM_MESSAGE && [bm_queue containsObject:@(code)]) return;
    [bm_queue addObject:@(code)];
    // The wait sleeps until an event arrives, so one is posted for it to look at the queue.
    [NSApp postEvent:[NSEvent otherEventWithType:NSEventTypeApplicationDefined location:NSZeroPoint modifierFlags:0
                                       timestamp:0 windowNumber:0 context:nil subtype:0 data1:0 data2:0]
             atStart:NO];
}

static bool bm_login_enabled(void) {
    return SMAppService.mainAppService.status == SMAppServiceStatusEnabled;
}

@interface BMTray : NSObject <NSMenuDelegate> {
@public
    NSStatusItem *item;
    NSMenu *menu;
}
- (void)pick:(NSMenuItem *)sender;
@end

@implementation BMTray
- (void)pick:(NSMenuItem *)sender {
    bm_push((int)sender.tag);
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

// A template image: only its alpha counts, and the system tints it. `bite` is how far down the
// upper edge of the hole and its fangs go.
static NSImage *bm_icon(CGFloat bite) {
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
        void (^jaw)(CGFloat, CGFloat) = ^(CGFloat x, CGFloat y) { line(x, MIN(y + bite, 84.5)); };
        jaw(17.0, 46.0);
        jaw(24.6, 45.9);
        jaw(33.0, 74.0);
        jaw(41.5, 45.6);
        jaw(58.4, 45.4);
        jaw(67.0, 74.0);
        jaw(75.7, 45.1);
        jaw(83.0, 45.0);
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
    for (int n = 1; n <= 20; n++) {
        if ([key isEqualToString:[NSString stringWithFormat:@"F%d", n]]) {
            equivalent = [NSString stringWithFormat:@"%C", (unichar)(NSF1FunctionKey + n - 1)];
        }
    }
    // Otherwise the system may show another key, one that suits the keyboard layout.
    entry.allowsAutomaticKeyEquivalentLocalization = NO;
    entry.keyEquivalent = equivalent;
    entry.keyEquivalentModifierMask = equivalent.length > 0 ? modifiers : 0;
}

static void bm_tray_open(NSArray<NSString *> *names) {
    BMTray *tray = [BMTray new];
    tray->menu = bm_menu(names, tray);
    tray->item = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
    tray->item.button.image = bm_icon(0);
    tray->item.button.accessibilityLabel = @"Bitemark";
    tray->item.menu = tray->menu;
    bm_tray = tray;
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

// Whether any key but the modifiers is held, also in a keyboard that is not QWERTY.
bool bm_key_down(void) {
    for (CGKeyCode code = 0; code < 128; code++) {
        // From the right Cmd to fn. Caps Lock, one of them, may count as held while it is on.
        if (code >= kVK_RightCommand && code <= kVK_Function) continue;
        if (CGEventSourceKeyState(kCGEventSourceStateCombinedSessionState, code)) return true;
    }
    return false;
}

// Which of F13 to F20 is held, 0 when none is. If one is: its number in the low 8 bits, and from bit 8
// on one bit each for Cmd, Shift, Option and Control. Fn and Caps Lock are not modifiers.
uint32_t bm_extra_key(void) {
    static const CGKeyCode codes[] = { kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20 };
    for (uint32_t i = 0; i < sizeof codes / sizeof codes[0]; i++) {
        if (!CGEventSourceKeyState(kCGEventSourceStateCombinedSessionState, codes[i])) continue;
        CGEventFlags flags = CGEventSourceFlagsState(kCGEventSourceStateCombinedSessionState);
        uint32_t held = 13 + i;
        if (flags & kCGEventFlagMaskCommand) held |= 1u << 8;
        if (flags & kCGEventFlagMaskShift) held |= 1u << 9;
        if (flags & kCGEventFlagMaskAlternate) held |= 1u << 10;
        if (flags & kCGEventFlagMaskControl) held |= 1u << 11;
        return held;
    }
    return 0;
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

// The resident program: it runs the event loop by hand and takes from the queue.

@interface BMResident : NSObject <NSApplicationDelegate>
@end

@implementation BMResident
// Without an answer AppKit ends the process at once, and a loop run by hand never comes back.
- (NSApplicationTerminateReply)applicationShouldTerminate:(NSApplication *)sender {
    bm_push(BM_QUIT + 1);
    return NSTerminateCancel;
}

// The quit asked by another process. The handler of AppKit calls `terminate:`, and its cancel answers
// with an error: macOS would say that the logout was interrupted. Here the reply has no error.
- (void)quitAsked:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply {
    bm_push(BM_QUIT + 1);
}
@end

// The application does not retain its delegate.
static BMResident *bm_resident;

// `titles` is the eight titles, one per line. 0 on success, -1 on error.
int32_t bm_reside(const uint8_t *titles, size_t len) {
    @autoreleasepool {
        NSArray<NSString *> *names = [bm_string(titles, len) componentsSeparatedByString:@"\n"];
        if (names.count != BM_ENTRIES) return -1;
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:NSApplicationActivationPolicyAccessory];
        bm_resident = [BMResident new];
        NSApp.delegate = bm_resident;
        [NSApp finishLaunching];
        // After `finishLaunching`, which would put the handler of AppKit in its place.
        [NSAppleEventManager.sharedAppleEventManager setEventHandler:bm_resident
                                                        andSelector:@selector(quitAsked:reply:)
                                                      forEventClass:kCoreEventClass
                                                         andEventID:kAEQuitApplication];
        bm_tray_open(names);
        return 0;
    }
}

// The watch of one end of a link. Its callbacks are one shot.
@interface BMWatch : NSObject {
@public
    CFFileDescriptorRef ref;
    CFRunLoopSourceRef source;
    bool writing;
}
@end

@implementation BMWatch
@end

static NSMutableDictionary<NSNumber *, BMWatch *> *bm_watches;

static void bm_ready(CFFileDescriptorRef ref, CFOptionFlags types, void *info) { bm_push(BM_MESSAGE); }

static void bm_watch(int fd) {
    BMWatch *watch = [BMWatch new];
    watch->ref = CFFileDescriptorCreate(NULL, fd, false, bm_ready, NULL);
    if (watch->ref == NULL) return;
    watch->source = CFFileDescriptorCreateRunLoopSource(NULL, watch->ref, 0);
    CFRunLoopAddSource(CFRunLoopGetMain(), watch->source, kCFRunLoopCommonModes);
    if (bm_watches == nil) bm_watches = [NSMutableDictionary new];
    bm_watches[@(fd)] = watch;
}

static NSEvent *bm_next_event(NSDate *until) {
    return [NSApp nextEventMatchingMask:NSEventMaskAny untilDate:until inMode:NSDefaultRunLoopMode dequeue:YES];
}

// The next code of the queue, sleeping until there is one.
int32_t bm_wait_next(void) {
    @autoreleasepool {
        for (BMWatch *watch in bm_watches.objectEnumerator) {
            CFFileDescriptorEnableCallBacks(watch->ref, kCFFileDescriptorReadCallBack
                                            | (watch->writing ? kCFFileDescriptorWriteCallBack : 0));
        }
        while (bm_queue.count == 0) {
            @autoreleasepool {
                NSEvent *event = bm_next_event(NSDate.distantFuture);
                if (event) [NSApp sendEvent:event];
            }
        }
        int32_t code = bm_queue.firstObject.intValue;
        [bm_queue removeObjectAtIndex:0];
        return code;
    }
}

void bm_forget_late(void) {
    @autoreleasepool {
        // What the system has not delivered yet was also done before now. One call takes in one thing
        // and may answer nil with more pending, such as a press, so it is asked until nothing is left.
        // The limit is for a source that never stops.
        int idle = 0;
        for (int i = 0; i < 256 && idle < 2; i++) {
            @autoreleasepool {
                NSEvent *event = bm_next_event(NSDate.distantPast);
                // A click kept on the icon would open the menu in here, and what was chosen in it
                // would then be dropped.
                bool click = event.type == NSEventTypeLeftMouseDown || event.type == NSEventTypeRightMouseDown
                    || event.type == NSEventTypeOtherMouseDown;
                if (event && !click) [NSApp sendEvent:event];
                idle = event == nil && GetNumEventsInQueue(GetMainEventQueue()) == 0 ? idle + 1 : 0;
            }
        }
        [bm_queue filterUsingPredicate:[NSPredicate predicateWithBlock:^BOOL(NSNumber *code, NSDictionary *bindings) {
            return code.intValue == BM_QUIT + 1 || code.intValue == BM_MESSAGE;
        }]];
    }
}

static EventHotKeyRef bm_hotkey;
static EventHandlerRef bm_hotkey_handler;

static OSStatus bm_pressed(EventHandlerCallRef next, EventRef event, void *context) {
    @autoreleasepool {
        bm_push(BM_HOTKEY);
    }
    return noErr;
}

void bm_release_hotkey(void) {
    if (bm_hotkey != NULL) UnregisterEventHotKey(bm_hotkey);
    bm_hotkey = NULL;
}

bool bm_hold_hotkey(uint32_t code, bool cmd, bool shift, bool opt, bool ctrl) {
    bm_release_hotkey();
    if (bm_hotkey_handler == NULL) {
        EventTypeSpec spec = { .eventClass = kEventClassKeyboard, .eventKind = kEventHotKeyPressed };
        if (InstallApplicationEventHandler(bm_pressed, 1, &spec, NULL, &bm_hotkey_handler) != noErr) return false;
    }
    UInt32 mods = (cmd ? cmdKey : 0) | (shift ? shiftKey : 0) | (opt ? optionKey : 0) | (ctrl ? controlKey : 0);
    EventHotKeyID name = { .signature = 'bmrk', .id = 1 };
    if (RegisterEventHotKey(code, mods, name, GetApplicationEventTarget(), 0, &bm_hotkey) != noErr) bm_hotkey = NULL;
    return bm_hotkey != NULL;
}

// How far down the jaw is at each step of a bite.
static const CGFloat bm_jaw[] = { 8, 17, 25, 25, 25, 17, 8, 0 };
static NSTimer *bm_biting;
static size_t bm_step;

void bm_bite(void) {
    @autoreleasepool {
        if (bm_tray == nil) return;
        // A bite that is under way starts over.
        bm_step = 0;
        if (bm_biting != nil) return;
        bm_biting = [NSTimer timerWithTimeInterval:0.06 repeats:YES block:^(NSTimer *timer) {
            bm_tray->item.button.image = bm_icon(bm_jaw[bm_step]);
            if (++bm_step == sizeof bm_jaw / sizeof bm_jaw[0]) {
                [timer invalidate];
                bm_biting = nil;
            }
        }];
        [NSRunLoop.mainRunLoop addTimer:bm_biting forMode:NSRunLoopCommonModes];
    }
}

// Starts this program with `end` as its descriptor 0. Returns its pid, or -1.
static pid_t bm_spawn_editor(int end, bool has_out, bool has_err) {
    const char *program = NSBundle.mainBundle.executablePath.fileSystemRepresentation;
    char *argv[] = { (char *)program, "--editor", NULL };
    posix_spawn_file_actions_t actions;
    posix_spawnattr_t attributes;
    if (posix_spawn_file_actions_init(&actions) != 0) return -1;
    if (posix_spawnattr_init(&attributes) != 0) {
        posix_spawn_file_actions_destroy(&actions);
        return -1;
    }
    // Only the descriptors named here get to the editor.
    posix_spawnattr_setflags(&attributes, POSIX_SPAWN_CLOEXEC_DEFAULT);
    posix_spawn_file_actions_adddup2(&actions, end, 0);
    for (int fd = 1; fd <= 2; fd++) {
        // A free number would go to the next file opened, which would then get the log lines.
        if (fd == 1 ? has_out : has_err) posix_spawn_file_actions_addinherit_np(&actions, fd);
        else posix_spawn_file_actions_addopen(&actions, fd, "/dev/null", O_WRONLY, 0);
    }
    pid_t pid = -1;
    if (posix_spawn(&pid, program, &actions, &attributes, argv, *_NSGetEnviron()) != 0) pid = -1;
    posix_spawnattr_destroy(&attributes);
    posix_spawn_file_actions_destroy(&actions);
    return pid;
}

// Waits for `pid` once it ends, away from the main thread. SIGCHLD is left alone, since others
// wait for their own children.
static void bm_reap(pid_t pid) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ queue = dispatch_queue_create("bitemark.reap", DISPATCH_QUEUE_SERIAL); });
    dispatch_source_t ended = dispatch_source_create(DISPATCH_SOURCE_TYPE_PROC, (uintptr_t)pid, DISPATCH_PROC_EXIT, queue);
    dispatch_source_set_event_handler(ended, ^{
        if (dispatch_source_testcancel(ended)) return;
        while (waitpid(pid, NULL, 0) < 0 && errno == EINTR) {}
        dispatch_source_cancel(ended);
    });
    // It may have ended before the source was watching.
    dispatch_source_set_registration_handler(ended, ^{
        if (waitpid(pid, NULL, WNOHANG) == pid) dispatch_source_cancel(ended);
    });
    dispatch_resume(ended);
}

// Returns the descriptor of our end of the link, or -1.
int32_t bm_editor_start(void) {
    @autoreleasepool {
        // Asked before the sockets take the free numbers.
        bool has_out = fcntl(1, F_GETFD) != -1;
        bool has_err = fcntl(2, F_GETFD) != -1;
        int pair[2];
        if (socketpair(AF_UNIX, SOCK_STREAM, 0, pair) != 0) return -1;
        // Above 2, so that neither end is taken for a standard descriptor.
        int ours = fcntl(pair[0], F_DUPFD_CLOEXEC, 3);
        int theirs = fcntl(pair[1], F_DUPFD_CLOEXEC, 3);
        close(pair[0]);
        close(pair[1]);
        int on = 1;
        pid_t pid = -1;
        if (ours >= 0 && theirs >= 0
            && setsockopt(ours, SOL_SOCKET, SO_NOSIGPIPE, &on, sizeof on) == 0
            && setsockopt(theirs, SOL_SOCKET, SO_NOSIGPIPE, &on, sizeof on) == 0
            && fcntl(ours, F_SETFL, O_NONBLOCK) == 0) {
            pid = bm_spawn_editor(theirs, has_out, has_err);
        }
        if (theirs >= 0) close(theirs);
        if (pid < 0) {
            if (ours >= 0) close(ours);
            return -1;
        }
        bm_reap(pid);
        bm_watch(ours);
        return ours;
    }
}

void bm_link_adopt(int32_t fd) {
    (void)fcntl(fd, F_SETFL, fcntl(fd, F_GETFL) | O_NONBLOCK);
    (void)fcntl(fd, F_SETFD, FD_CLOEXEC);
}

// The bytes read, 0 when there are none for now, -1 when the other end is gone.
int64_t bm_link_read(int32_t fd, uint8_t *out, size_t cap) {
    ssize_t n = read(fd, out, cap);
    if (n > 0) return n;
    return n < 0 && (errno == EAGAIN || errno == EINTR) ? 0 : -1;
}

// The bytes written, 0 when none fits for now, -2 when the system has no buffers for them, -1 when
// the other end is gone.
int64_t bm_link_write(int32_t fd, const uint8_t *bytes, size_t len) {
    ssize_t n = write(fd, bytes, len);
    if (n >= 0) return n;
    if (errno == ENOBUFS) return -2;
    return errno == EAGAIN || errno == EINTR ? 0 : -1;
}

void bm_link_wake_writable(int32_t fd, bool on) {
    @autoreleasepool {
        BMWatch *watch = bm_watches[@(fd)];
        // The editor has no watch: its own loop reads the link.
        if (watch == nil) return;
        watch->writing = on;
        if (!on) CFFileDescriptorDisableCallBacks(watch->ref, kCFFileDescriptorWriteCallBack);
    }
}

void bm_link_close(int32_t fd) {
    @autoreleasepool {
        BMWatch *watch = bm_watches[@(fd)];
        if (watch != nil) {
            CFRunLoopSourceInvalidate(watch->source);
            CFFileDescriptorInvalidate(watch->ref);
            CFRelease(watch->source);
            CFRelease(watch->ref);
            [bm_watches removeObjectForKey:@(fd)];
        }
        close(fd);
    }
}

// Apart, so that a trial program can put a private pasteboard here.
static NSPasteboard *bm_pasteboard(void) { return NSPasteboard.generalPasteboard; }

// 0 on success, -1 on error.
int32_t bm_copy_file(const uint8_t *path, size_t len) {
    @autoreleasepool {
        NSString *file = bm_string(path, len);
        if (file.length == 0) return -1;
        // Mapped: bytes that are read stay in the memory of the process after the copy.
        NSData *png = [NSData dataWithContentsOfFile:file options:NSDataReadingMappedAlways error:nil];
        if (png.length == 0) return -1;
        NSPasteboard *board = bm_pasteboard();
        [board clearContents];
        return [board setData:png forType:NSPasteboardTypePNG] ? 0 : -1;
    }
}
