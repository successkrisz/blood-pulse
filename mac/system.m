#import <AppKit/AppKit.h>

// Keep Finder launches separate from the terminal even when Launch Services adds arguments.
int32_t pulse_bundled(void) {
    return [NSBundle.mainBundle.bundleIdentifier isEqualToString:@"local.pomodoro.Pulse"];
}

int32_t pulse_setup(void) {
    NSWindow *window = NSApp.keyWindow ?: NSApp.windows.firstObject;
    for (NSWindow *candidate in NSApp.windows) {
        if ([candidate.title isEqualToString:@"Pulse"]) { window = candidate; break; }
    }
    window.collectionBehavior &= ~NSWindowCollectionBehaviorFullScreenPrimary;
    window.styleMask &= ~NSWindowStyleMaskResizable;
    window.movableByWindowBackground = YES;
    [NSUserDefaults.standardUserDefaults registerDefaults:@{@"sound": @YES}];
    return [NSUserDefaults.standardUserDefaults boolForKey:@"sound"];
}

void pulse_sound(int32_t enabled) {
    [NSUserDefaults.standardUserDefaults setBool:enabled forKey:@"sound"];
}

int32_t pulse_reduced(void) {
    return NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceMotion;
}

void pulse_chime(int32_t sound) {
    if (sound) [[NSSound soundNamed:@"Glass"] play];
    [NSApp requestUserAttention:NSInformationalRequest];
}
