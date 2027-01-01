// Benchmark of Bitemark against Shottr. Run it through scripts/bench.sh.
// The clipboard content is never read, only its change counter.
#import <Carbon/Carbon.h> // Only for the kVK_ key codes.
#import <Cocoa/Cocoa.h>
#include <libproc.h>
#include <mach/mach_time.h>
#include <signal.h>

#define APPS 2

static const char *const USAGE =
    "usage: scripts/bench.sh [--idle] [--rounds N] [--bitemark-key KEY] [--shottr-key KEY]\n"
    "  --rounds  1 to 20, default 5\n"
    "  KEY       modifiers (shift, cmd, alt, ctrl) and one key, like shift+cmd+2\n";

typedef struct {
    CGKeyCode code;
    CGEventFlags flags;
} Hotkey;

typedef struct {
    NSString *name;
    NSString *bundle;
    NSString *keyName; // nil when there is no hotkey to press
    Hotkey key;
    NSMutableDictionary *result;
    NSMutableArray *rounds;
    BOOL running;
} App;

// ---- Waiting ----

static NSString *run(NSString *path, NSArray<NSString *> *args) {
    NSTask *task = [NSTask new];
    NSPipe *pipe = [NSPipe pipe];
    task.executableURL = [NSURL fileURLWithPath:path];
    task.arguments = args;
    task.standardOutput = pipe;
    task.standardError = NSFileHandle.fileHandleWithNullDevice;
    if (![task launchAndReturnError:NULL]) return nil;
    NSData *data = [pipe.fileHandleForReading readDataToEndOfFile];
    [task waitUntilExit];
    if (task.terminationStatus != 0) return nil;
    return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
}

static BOOL bsdInfo(pid_t pid, struct proc_bsdinfo *info) {
    return proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, info, sizeof *info) == (int)sizeof *info;
}

// Processes that run from the bundle, and all their descendants.
static NSSet<NSNumber *> *processesOf(NSString *bundle) {
    static pid_t pids[16384];
    int count = proc_listallpids(pids, sizeof pids);
    NSString *prefix = [bundle stringByAppendingString:@"/Contents/MacOS/"];
    NSMutableSet *found = [NSMutableSet set];
    for (int i = 0; i < count; i++) {
        char path[PROC_PIDPATHINFO_MAXSIZE];
        if (proc_pidpath(pids[i], path, sizeof path) <= 0) continue;
        if ([@(path) hasPrefix:prefix]) [found addObject:@(pids[i])];
    }
    NSUInteger before;
    do {
        before = found.count;
        for (int i = 0; i < count; i++) {
            struct proc_bsdinfo info;
            if (bsdInfo(pids[i], &info) && [found containsObject:@((pid_t)info.pbi_ppid)])
                [found addObject:@(pids[i])];
        }
    } while (found.count != before);
    return found;
}

// Processor time by pid, in milliseconds.
static NSDictionary<NSNumber *, NSNumber *> *cpuTimes(NSSet<NSNumber *> *pids) {
    mach_timebase_info_data_t base;
    mach_timebase_info(&base);
    NSMutableDictionary *times = [NSMutableDictionary dictionary];
    for (NSNumber *pid in pids) {
        struct rusage_info_v2 usage;
        if (proc_pid_rusage(pid.intValue, RUSAGE_INFO_V2, (rusage_info_t *)&usage) != 0) continue;
        double ticks = (double)(usage.ri_user_time + usage.ri_system_time);
        times[pid] = @(ticks * base.numer / base.denom / 1e6);
    }
    return times;
}

static NSNumber *footprintBytes(NSSet<NSNumber *> *pids) {
    NSString *file = [NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString];
    NSMutableArray *args = [@[ @"-j", file, @"-f", @"bytes", @"--noCategories" ] mutableCopy];
    for (NSNumber *pid in pids) [args addObject:pid.stringValue];
    NSString *output = run(@"/usr/bin/footprint", args);
    NSData *data = [NSData dataWithContentsOfFile:file];
    [NSFileManager.defaultManager removeItemAtPath:file error:NULL];
    if (!output || !data) return nil;
    NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
    return json[@"total footprint"];
}

// Seconds since the oldest process of the set started.
static NSNumber *openSeconds(NSSet<NSNumber *> *pids) {
    uint64_t oldest = 0;
    for (NSNumber *pid in pids) {
        struct proc_bsdinfo info;
        if (bsdInfo(pid.intValue, &info) && (!oldest || info.pbi_start_tvsec < oldest))
            oldest = info.pbi_start_tvsec;
    }
    return oldest ? @((long long)(NSDate.date.timeIntervalSince1970 - oldest)) : nil;
}

static void measureWaiting(App *apps) {
    NSSet *pids[APPS];
    NSDictionary *start[APPS];
    for (int i = 0; i < APPS; i++) {
        pids[i] = processesOf(apps[i].bundle);
        apps[i].running = pids[i].count > 0;
        apps[i].result[@"running"] = @(apps[i].running);
        start[i] = cpuTimes(pids[i]);
    }
    printf("Measuring while both wait (10 s)...\n");
    fflush(stdout);
    [NSThread sleepForTimeInterval:10];
    // Both windows close before the slower tools run, so that they cover the same 10 s.
    NSDictionary *end[APPS];
    for (int i = 0; i < APPS; i++) {
        pids[i] = processesOf(apps[i].bundle);
        end[i] = cpuTimes(pids[i]);
    }
    for (int i = 0; i < APPS; i++) {
        if (!apps[i].running) continue;
        NSMutableDictionary *r = apps[i].result;
        NSString *plist = [apps[i].bundle stringByAppendingPathComponent:@"Contents/Info.plist"];
        r[@"version"] = [NSDictionary dictionaryWithContentsOfFile:plist][@"CFBundleShortVersionString"];
        NSString *du = run(@"/usr/bin/du", @[ @"-sk", apps[i].bundle ]);
        if (du) r[@"size_kb"] = @(du.longLongValue);
        r[@"processes"] = @(pids[i].count);
        r[@"footprint_bytes"] = footprintBytes(pids[i]);
        double cpu = 0;
        for (NSNumber *pid in end[i]) cpu += [end[i][pid] doubleValue] - [start[i][pid] doubleValue];
        r[@"cpu_ms_in_10s"] = @(cpu);
        r[@"open_seconds"] = openSeconds(pids[i]);
    }
}

// ---- Keys ----

static BOOL parseHotkey(NSString *text, Hotkey *out) {
    static const struct {
        const char *name;
        int code;
    } keys[] = {
        {"a", kVK_ANSI_A}, {"b", kVK_ANSI_B}, {"c", kVK_ANSI_C}, {"d", kVK_ANSI_D},
        {"e", kVK_ANSI_E}, {"f", kVK_ANSI_F}, {"g", kVK_ANSI_G}, {"h", kVK_ANSI_H},
        {"i", kVK_ANSI_I}, {"j", kVK_ANSI_J}, {"k", kVK_ANSI_K}, {"l", kVK_ANSI_L},
        {"m", kVK_ANSI_M}, {"n", kVK_ANSI_N}, {"o", kVK_ANSI_O}, {"p", kVK_ANSI_P},
        {"q", kVK_ANSI_Q}, {"r", kVK_ANSI_R}, {"s", kVK_ANSI_S}, {"t", kVK_ANSI_T},
        {"u", kVK_ANSI_U}, {"v", kVK_ANSI_V}, {"w", kVK_ANSI_W}, {"x", kVK_ANSI_X},
        {"y", kVK_ANSI_Y}, {"z", kVK_ANSI_Z}, {"0", kVK_ANSI_0}, {"1", kVK_ANSI_1},
        {"2", kVK_ANSI_2}, {"3", kVK_ANSI_3}, {"4", kVK_ANSI_4}, {"5", kVK_ANSI_5},
        {"6", kVK_ANSI_6}, {"7", kVK_ANSI_7}, {"8", kVK_ANSI_8}, {"9", kVK_ANSI_9},
        {"f1", kVK_F1}, {"f2", kVK_F2}, {"f3", kVK_F3}, {"f4", kVK_F4},
        {"f5", kVK_F5}, {"f6", kVK_F6}, {"f7", kVK_F7}, {"f8", kVK_F8},
        {"f9", kVK_F9}, {"f10", kVK_F10}, {"f11", kVK_F11}, {"f12", kVK_F12},
        {"space", kVK_Space},
    };
    Hotkey key = {0, 0};
    BOOL haveKey = NO, isFunction = NO;
    for (NSString *part in [text.lowercaseString componentsSeparatedByString:@"+"]) {
        if ([part isEqualToString:@"shift"]) key.flags |= kCGEventFlagMaskShift;
        else if ([part isEqualToString:@"cmd"]) key.flags |= kCGEventFlagMaskCommand;
        else if ([part isEqualToString:@"alt"] || [part isEqualToString:@"opt"])
            key.flags |= kCGEventFlagMaskAlternate;
        else if ([part isEqualToString:@"ctrl"]) key.flags |= kCGEventFlagMaskControl;
        else {
            if (haveKey) return NO;
            for (size_t i = 0; i < sizeof keys / sizeof *keys; i++) {
                if (![part isEqualToString:@(keys[i].name)]) continue;
                key.code = (CGKeyCode)keys[i].code;
                haveKey = YES;
                isFunction = part.length > 1 && [part hasPrefix:@"f"];
            }
            if (!haveKey) return NO;
        }
    }
    // A bare letter would be typed into whatever has the keyboard.
    if (!haveKey || (!key.flags && !isFunction)) return NO;
    *out = key;
    return YES;
}

// ---- Input ----

static volatile sig_atomic_t interrupted = 0;
static BOOL buttonDown = NO;
static CGPoint mouseHome;

static void onSignal(int sig) {
    (void)sig;
    interrupted = 1;
}

static void postKey(CGKeyCode code, BOOL down, CGEventFlags flags) {
    CGEventRef event = CGEventCreateKeyboardEvent(NULL, code, down);
    CGEventSetFlags(event, flags);
    CGEventPost(kCGHIDEventTap, event);
    CFRelease(event);
    usleep(2000);
}

// Presses and releases in one go: nothing in here can leave a key down.
static void pressHotkey(Hotkey key) {
    static const struct {
        CGEventFlags flag;
        CGKeyCode code;
    } mods[] = {
        {kCGEventFlagMaskControl, kVK_Control},
        {kCGEventFlagMaskAlternate, kVK_Option},
        {kCGEventFlagMaskShift, kVK_Shift},
        {kCGEventFlagMaskCommand, kVK_Command},
    };
    CGEventFlags held = 0;
    for (int i = 0; i < 4; i++) {
        if (!(key.flags & mods[i].flag)) continue;
        held |= mods[i].flag;
        postKey(mods[i].code, YES, held);
    }
    postKey(key.code, YES, held);
    postKey(key.code, NO, held);
    for (int i = 3; i >= 0; i--) {
        if (!(key.flags & mods[i].flag)) continue;
        held &= ~mods[i].flag;
        postKey(mods[i].code, NO, held);
    }
}

static void postMouse(CGEventType type, CGPoint at) {
    CGEventRef event = CGEventCreateMouseEvent(NULL, type, at, kCGMouseButtonLeft);
    CGEventSetFlags(event, 0);
    CGEventPost(kCGHIDEventTap, event);
    CFRelease(event);
}

static CGPoint mouseLocation(void) {
    CGEventRef event = CGEventCreate(NULL);
    CGPoint at = CGEventGetLocation(event);
    CFRelease(event);
    return at;
}

static void checkInterrupt(void) {
    if (!interrupted) return;
    if (buttonDown) postMouse(kCGEventLeftMouseUp, mouseLocation());
    usleep(20000);
    CGWarpMouseCursorPosition(mouseHome);
    printf("\nInterrupted.\n");
    exit(130);
}

static void pause_ms(int ms) {
    for (int i = 0; i < ms; i += 5) {
        checkInterrupt();
        usleep(5000);
    }
    checkInterrupt();
}

// ---- Times ----

static uint64_t now_ns(void) { return clock_gettime_nsec_np(CLOCK_UPTIME_RAW); }

static double since_ms(uint64_t start) { return (double)(now_ns() - start) / 1e6; }

static long clipboardCount(void) {
    @autoreleasepool {
        return (long)NSPasteboard.generalPasteboard.changeCount;
    }
}

static NSArray<NSDictionary *> *windowsOnScreen(void) {
    return CFBridgingRelease(CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly, kCGNullWindowID));
}

static BOOL coversADisplay(NSDictionary *window) {
    CGRect bounds;
    CFDictionaryRef dict = (__bridge CFDictionaryRef)window[(id)kCGWindowBounds];
    if (!dict || !CGRectMakeWithDictionaryRepresentation(dict, &bounds)) return NO;
    CGDirectDisplayID displays[16];
    uint32_t count = 0;
    CGGetActiveDisplayList(16, displays, &count);
    for (uint32_t i = 0; i < count; i++)
        if (CGRectContainsRect(bounds, CGRectInset(CGDisplayBounds(displays[i]), 1, 1))) return YES;
    return NO;
}

// Running processes called `screencapture`.
static NSSet<NSNumber *> *screencaptures(void) {
    static pid_t pids[16384];
    int count = proc_listallpids(pids, sizeof pids);
    NSMutableSet *found = [NSMutableSet set];
    for (int i = 0; i < count; i++) {
        char name[2 * MAXCOMLEN + 1];
        if (proc_name(pids[i], name, sizeof name) > 0 && !strcmp(name, "screencapture"))
            [found addObject:@(pids[i])];
    }
    return found;
}

static BOOL newScreencapture(NSSet<NSNumber *> *before) {
    return ![screencaptures() isSubsetOfSet:before];
}

static BOOL newDisplayWindow(NSSet *before) {
    @autoreleasepool {
        for (NSDictionary *window in windowsOnScreen())
            if (![before containsObject:window[(id)kCGWindowNumber]] && coversADisplay(window)) return YES;
        return NO;
    }
}

static NSDictionary *timeRound(Hotkey key, int round) {
    NSMutableSet *before = [NSMutableSet set];
    for (NSDictionary *window in windowsOnScreen()) [before addObject:window[(id)kCGWindowNumber]];

    NSSet *capturesBefore = screencaptures();

    checkInterrupt();
    uint64_t start = now_ns();
    pressHotkey(key);
    id picker = NSNull.null;
    BOOL capturing = NO;
    while (picker == NSNull.null && since_ms(start) < 1500) {
        if (newDisplayWindow(before)) picker = @(since_ms(start));
        else if (!capturing) capturing = newScreencapture(capturesBefore);
        checkInterrupt();
        usleep(2000);
    }

    // The mouse is never dragged without a sign that the app waits for a selection: it could move
    // or select something of the user's.
    BOOL waiting = picker != NSNull.null || capturing;
    CGRect main = CGDisplayBounds(CGMainDisplayID());
    CGPoint from = CGPointMake(CGRectGetMidX(main) - 200, CGRectGetMidY(main) - 150);
    CGPoint to = CGPointMake(from.x + 400, from.y + 300);
    // Lets the picker get ready for the mouse. Not part of either time.
    if (picker != NSNull.null) pause_ms(150);
    if (waiting) waiting = newDisplayWindow(before) || newScreencapture(capturesBefore);
    long count = 0;
    if (waiting) {
        postMouse(kCGEventMouseMoved, from);
        pause_ms(50);
        count = clipboardCount();
        // Looked at again, as close to the button going down as it can be.
        waiting = newDisplayWindow(before) || newScreencapture(capturesBefore);
    }

    id paste = NSNull.null;
    if (waiting) {
        postMouse(kCGEventLeftMouseDown, from);
        buttonDown = YES;
        for (int step = 1; step <= 10; step++) {
            pause_ms(10);
            postMouse(kCGEventLeftMouseDragged, CGPointMake(from.x + 40 * step, from.y + 30 * step));
        }
        postMouse(kCGEventLeftMouseUp, to);
        buttonDown = NO;

        uint64_t up = now_ns();
        while (since_ms(up) < 5000) {
            if (clipboardCount() != count) {
                paste = @(since_ms(up));
                break;
            }
            checkInterrupt();
            usleep(1000);
        }
    } else {
        picker = NSNull.null;
    }
    if (paste == NSNull.null) {
        postKey(kVK_Escape, YES, 0);
        postKey(kVK_Escape, NO, 0);
    }

    count = clipboardCount();
    uint64_t still = now_ns();
    while (since_ms(still) < 1000) {
        pause_ms(20);
        long latest = clipboardCount();
        if (latest != count) {
            count = latest;
            still = now_ns();
        }
    }
    NSMutableDictionary *result = [@{ @"round" : @(round), @"picker_ms" : picker, @"paste_ms" : paste,
                                      @"failed" : @(paste == NSNull.null) } mutableCopy];
    if (!waiting) result[@"reason"] = @"no picker";
    return result;
}

static NSDictionary *summary(NSArray *rounds, NSString *field) {
    NSMutableArray<NSNumber *> *values = [NSMutableArray array];
    for (NSDictionary *round in rounds)
        if (round[field] != NSNull.null) [values addObject:round[field]];
    if (!values.count) return nil;
    [values sortUsingSelector:@selector(compare:)];
    NSUInteger n = values.count;
    double median = (values[(n - 1) / 2].doubleValue + values[n / 2].doubleValue) / 2;
    return @{ @"median" : @(median), @"min" : values[0], @"max" : values[n - 1] };
}

// Returns NO when the timed part did not start.
static BOOL measureTimes(App *apps, int rounds) {
    if (!AXIsProcessTrusted()) {
        printf("\nNot timing: this terminal may not control the mouse and the keyboard.\n"
               "Allow it in System Settings > Privacy & Security > Accessibility, then run this again.\n");
        return NO;
    }
    if (!isatty(STDIN_FILENO)) {
        printf("\nNot timing: there is no terminal to ask for permission to start.\n");
        return NO;
    }
    int timed = 0;
    for (int i = 0; i < APPS; i++) {
        if (!apps[i].keyName)
            printf("\n%s is not timed: it has no default hotkey, pass --shottr-key KEY.\n",
                   apps[i].name.UTF8String);
        else if (!apps[i].running)
            printf("\n%s is not timed: it is not running.\n", apps[i].name.UTF8String);
        else timed++;
    }
    if (!timed) return NO;

    printf("\nThe timed part uses the mouse and the keyboard for about %d seconds, replaces what is\n"
           "in the clipboard and leaves the windows that the apps open. Do not touch anything.\n"
           "Press Enter to start, or Ctrl+C to leave: ",
           timed * rounds * 3 + 1);
    fflush(stdout);
    int c;
    while ((c = getchar()) != '\n')
        if (c == EOF) return NO;

    mouseHome = mouseLocation();
    signal(SIGINT, onSignal);
    signal(SIGTERM, onSignal);
    signal(SIGHUP, onSignal);
    pause_ms(1000);

    for (int round = 1; round <= rounds; round++) {
        for (int i = 0; i < APPS; i++) {
            if (!apps[i].keyName || !apps[i].running) continue;
            // A hotkey that did nothing once is not pressed again.
            if (apps[i].rounds.lastObject[@"reason"]) continue;
            @autoreleasepool {
                printf("%s, round %d of %d\n", apps[i].name.UTF8String, round, rounds);
                fflush(stdout);
                [apps[i].rounds addObject:timeRound(apps[i].key, round)];
            }
        }
    }
    CGWarpMouseCursorPosition(mouseHome);
    signal(SIGINT, SIG_DFL);
    signal(SIGTERM, SIG_DFL);
    signal(SIGHUP, SIG_DFL);

    for (int i = 0; i < APPS; i++) {
        if (!apps[i].rounds.count) continue;
        NSUInteger failed = 0;
        for (NSDictionary *round in apps[i].rounds) failed += [round[@"failed"] boolValue];
        apps[i].result[@"rounds"] = apps[i].rounds;
        apps[i].result[@"failed"] = @(failed);
        apps[i].result[@"picker_ms"] = summary(apps[i].rounds, @"picker_ms");
        apps[i].result[@"paste_ms"] = summary(apps[i].rounds, @"paste_ms");
        if (apps[i].rounds.lastObject[@"reason"])
            printf("\nThe hotkey of %s (%s) did nothing in round %lu: no picker was seen, so the mouse was\n"
                   "not dragged and the app was not timed any more. Check the key and the permission of\n"
                   "this terminal.\n",
                   apps[i].name.UTF8String, apps[i].keyName.UTF8String, (unsigned long)apps[i].rounds.count);
        else if (failed == apps[i].rounds.count)
            printf("\nNo round of %s worked. Check the key (%s), the permission of this terminal,\n"
                   "and that the app copies to the clipboard after a capture.\n",
                   apps[i].name.UTF8String, apps[i].keyName.UTF8String);
    }
    return YES;
}

// ---- Report ----

static NSString *duration(NSNumber *seconds) {
    long long s = seconds.longLongValue;
    if (s >= 86400) return [NSString stringWithFormat:@"%lld d %lld h", s / 86400, s % 86400 / 3600];
    if (s >= 3600) return [NSString stringWithFormat:@"%lld h %lld min", s / 3600, s % 3600 / 60];
    if (s >= 60) return [NSString stringWithFormat:@"%lld min %lld s", s / 60, s % 60];
    return [NSString stringWithFormat:@"%lld s", s];
}

static NSString *cell(App app, int row) {
    NSDictionary *r = app.result;
    if (!app.running) return @"not running";
    switch (row) {
    case 0: return r[@"version"] ?: @"?";
    case 1:
        return r[@"size_kb"] ? [NSString stringWithFormat:@"%.1f MB", [r[@"size_kb"] doubleValue] / 1024] : @"?";
    case 2: return [r[@"processes"] stringValue];
    case 3:
        return r[@"footprint_bytes"]
                   ? [NSString stringWithFormat:@"%.1f MB", [r[@"footprint_bytes"] doubleValue] / 1048576]
                   : @"?";
    case 4: return [NSString stringWithFormat:@"%.1f ms", [r[@"cpu_ms_in_10s"] doubleValue]];
    case 5: return r[@"open_seconds"] ? duration(r[@"open_seconds"]) : @"?";
    case 6:
    case 7: {
        if (!app.rounds.count) return app.keyName ? @"not run" : @"no key";
        NSString *field = row == 6 ? @"picker_ms" : @"paste_ms";
        NSDictionary *s = r[field];
        if (!s) return row == 6 ? @"not seen" : @"failed";
        return [NSString stringWithFormat:@"%.0f (%.0f-%.0f)", [s[@"median"] doubleValue],
                                          [s[@"min"] doubleValue], [s[@"max"] doubleValue]];
    }
    default:
        if (!app.rounds.count) return app.keyName ? @"not run" : @"no key";
        return [NSString stringWithFormat:@"%@ of %lu", r[@"failed"], (unsigned long)app.rounds.count];
    }
}

static void printTable(App *apps, BOOL timed) {
    static const char *const labels[] = {
        "version",   "size on disk",
        "processes", "memory (footprint)",
        "processor in 10 s", "open for",
        "picker ms, median (min-max)", "paste ms, median (min-max)",
        "failed rounds",
    };
    printf("\n%-30s%-22s%-22s\n", "", apps[0].name.UTF8String, apps[1].name.UTF8String);
    for (int row = 0; row < (timed ? 9 : 6); row++)
        printf("%-30s%-22s%-22s\n", labels[row], cell(apps[0], row).UTF8String, cell(apps[1], row).UTF8String);
}

int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc < 2) {
            fprintf(stderr, "%s", USAGE);
            return 2;
        }
        NSString *root = @(argv[1]);
        BOOL idle = NO;
        int rounds = 5;
        NSString *bitemarkKey = @"shift+cmd+2", *shottrKey = nil;
        for (int i = 2; i < argc; i++) {
            NSString *arg = @(argv[i]);
            if ([arg isEqualToString:@"--idle"]) {
                idle = YES;
                continue;
            }
            if ([arg isEqualToString:@"-h"] || [arg isEqualToString:@"--help"]) {
                printf("%s", USAGE);
                return 0;
            }
            BOOL isRounds = [arg isEqualToString:@"--rounds"];
            BOOL isBitemark = [arg isEqualToString:@"--bitemark-key"];
            if (!isRounds && !isBitemark && ![arg isEqualToString:@"--shottr-key"]) {
                fprintf(stderr, "unknown argument: %s\n%s", argv[i], USAGE);
                return 2;
            }
            if (++i == argc) {
                fprintf(stderr, "%s needs a value\n%s", argv[i - 1], USAGE);
                return 2;
            }
            if (isRounds) {
                char *end;
                long value = strtol(argv[i], &end, 10);
                if (*end || end == argv[i] || value < 1 || value > 20) {
                    fprintf(stderr, "--rounds takes a number from 1 to 20, not '%s'\n", argv[i]);
                    return 2;
                }
                rounds = (int)value;
            } else if (isBitemark) {
                bitemarkKey = @(argv[i]);
            } else {
                shottrKey = @(argv[i]);
            }
        }

        // The one that is open: the installed one, or the one just built.
        NSString *bitemark = @"/Applications/Bitemark.app";
        NSString *built = [root stringByAppendingPathComponent:@"build/Bitemark.app"];
        if (processesOf(built).count || ![NSFileManager.defaultManager fileExistsAtPath:bitemark]) bitemark = built;

        App apps[APPS] = {
            {.name = @"Bitemark", .bundle = bitemark, .keyName = bitemarkKey},
            {.name = @"Shottr", .bundle = @"/Applications/Shottr.app", .keyName = shottrKey},
        };
        for (int i = 0; i < APPS; i++) {
            apps[i].result = [NSMutableDictionary dictionary];
            apps[i].rounds = [NSMutableArray array];
            if (apps[i].keyName && !parseHotkey(apps[i].keyName, &apps[i].key)) {
                fprintf(stderr, "not a hotkey: '%s'\n%s", apps[i].keyName.UTF8String, USAGE);
                return 2;
            }
        }

        measureWaiting(apps);
        BOOL timed = !idle && measureTimes(apps, rounds);
        printTable(apps, timed);

        NSDateFormatter *format = [NSDateFormatter new];
        format.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
        format.dateFormat = @"yyyy-MM-dd_HHmmss";
        NSString *date = [format stringFromDate:NSDate.date];
        NSString *file = [root stringByAppendingFormat:@"/build/bench/%@.json", date];
        NSDictionary *report = @{ @"date" : date, @"timed" : @(timed),
                                  @"bitemark" : apps[0].result, @"shottr" : apps[1].result };
        NSData *json = [NSJSONSerialization
            dataWithJSONObject:report
                       options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys
                         error:NULL];
        if (![json writeToFile:file atomically:YES]) {
            fprintf(stderr, "could not write %s\n", file.UTF8String);
            return 1;
        }
        printf("\nJSON: %s\n", file.UTF8String);

        NSString *open[APPS];
        for (int i = 0; i < APPS; i++) {
            NSNumber *seconds = apps[i].result[@"open_seconds"];
            open[i] = seconds ? duration(seconds) : @"not running";
        }
        printf("Uneven: open for %s (Bitemark) and %s (Shottr), and the apps do different things on the way.\n",
               open[0].UTF8String, open[1].UTF8String);
    }
    return 0;
}
