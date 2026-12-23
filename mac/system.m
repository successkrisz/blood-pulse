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

// AppKit owns the menu. Blood consumes its actions on the next event-loop turn.
@interface PulseStatus : NSObject <NSMenuDelegate>
@property(nonatomic, strong) NSStatusItem *item;
@property(nonatomic, strong) NSMenuItem *heading;
@property(nonatomic, strong) NSMenuItem *toggle;
@property(nonatomic, strong) NSMenuItem *reset;
@property(nonatomic, strong) NSMenuItem *skip;
@property(nonatomic, strong) NSTimer *trackingTimer;
@property(nonatomic) uint64_t deadline;
@property(nonatomic) int32_t pending;
@end

static PulseStatus *status;
extern uint64_t pulse_now(void);

@implementation PulseStatus
- (NSMenuItem *)add:(NSString *)title tag:(NSInteger)tag {
    NSMenuItem *entry = [self.item.menu addItemWithTitle:title action:@selector(selectItem:) keyEquivalent:@""];
    entry.target = self;
    entry.tag = tag;
    return entry;
}

- (instancetype)init {
    if (!(self = [super init])) return nil;
    _item = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    _item.autosaveName = @"PulseTimer";
    _item.button.font = [NSFont monospacedDigitSystemFontOfSize:13 weight:NSFontWeightMedium];
    _item.button.image = [NSImage imageWithSystemSymbolName:@"drop.fill" accessibilityDescription:@"Pulse"];
    _item.button.imagePosition = NSImageLeading;
    _item.menu = [[NSMenu alloc] initWithTitle:@"Pulse"];
    _item.menu.delegate = self;
    _item.menu.autoenablesItems = NO;
    _heading = [_item.menu addItemWithTitle:@"Pulse" action:nil keyEquivalent:@""];
    _heading.enabled = NO;
    [_item.menu addItem:NSMenuItem.separatorItem];
    _toggle = [self add:@"Start" tag:1];
    _reset = [self add:@"Reset interval" tag:2];
    _skip = [self add:@"Skip interval" tag:3];
    [_item.menu addItem:NSMenuItem.separatorItem];
    [self add:@"Show Pulse" tag:4];
    [self add:@"Quit Pulse" tag:5];
    return self;
}

- (void)selectItem:(NSMenuItem *)sender {
    self.pending = (int32_t)sender.tag;
}

- (void)displaySeconds:(uint64_t)seconds {
    NSString *title = [NSString stringWithFormat:@" %02llu:%02llu", seconds / 60, seconds % 60];
    if (![self.item.button.title isEqual:title]) self.item.button.title = title;
}

// Menu tracking runs a nested AppKit loop. Keep the readout live and return
// to the Blood loop at expiry so it can advance the phase and sound the bell.
- (void)menuWillOpen:(NSMenu *)menu {
    if (!self.deadline) return;
    self.trackingTimer = [NSTimer timerWithTimeInterval:0.2 repeats:YES block:^(NSTimer *timer) {
        uint64_t now = pulse_now();
        if (now >= self.deadline) [menu cancelTracking];
        else [self displaySeconds:(self.deadline - now + 999) / 1000];
    }];
    [NSRunLoop.mainRunLoop addTimer:self.trackingTimer forMode:NSEventTrackingRunLoopMode];
}

- (void)menuDidClose:(NSMenu *)menu {
    [self.trackingTimer invalidate];
    self.trackingTimer = nil;
}
@end

void pulse_status(uint64_t phase, uint64_t seconds, uint64_t deadline, int32_t paused, int32_t blocked) {
    @autoreleasepool {
        if (!status) status = [PulseStatus new];
        status.deadline = deadline;
        NSString *name = @[@"Focus", @"Short break", @"Long break"][phase];
        NSString *state = deadline ? @"Running" : paused ? @"Paused" : @"Ready";
        NSString *title = blocked == 2 ? @"Timer unavailable" : [NSString stringWithFormat:@"%@ · %@", name, state];
        if (![status.heading.title isEqual:title]) {
            status.heading.title = title;
            status.item.button.toolTip = [@"Pulse · " stringByAppendingString:title];
            status.toggle.title = deadline ? @"Pause" : paused ? @"Resume" : @"Start";
        }
        status.toggle.enabled = status.reset.enabled = status.skip.enabled = !blocked;
        if (blocked == 2) status.item.button.title = @" —";
        else [status displaySeconds:seconds];
    }
}

int32_t pulse_menu_action(void) {
    int32_t action = status.pending;
    status.pending = 0;
    return action;
}

void pulse_remove_status(void) {
    if (status) [NSStatusBar.systemStatusBar removeStatusItem:status.item];
    status = nil;
}
