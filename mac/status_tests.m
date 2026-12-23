// Run separately from the headless tests because NSStatusBar needs a login session.
#import "system.m"
#include <assert.h>

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        pulse_status(0, 1500, 0, 0, 0);
        assert(status.item.visible);
        assert(status.item.button.image != nil);
        assert([status.item.button.title isEqual:@" 25:00"]);
        assert([status.toggle.title isEqual:@"Start"]);
        assert([status.heading.title isEqual:@"Focus · Ready"]);
        assert(status.toggle.enabled);
        NSArray *items = @[status.toggle, status.reset, status.skip,
                           [status.item.menu itemWithTag:4], [status.item.menu itemWithTag:5]];
        int tag = 1;
        for (NSMenuItem *entry in items) {
            assert(entry.target == status && entry.action == @selector(selectItem:));
            [status selectItem:entry];
            assert(pulse_menu_action() == tag++);
            assert(pulse_menu_action() == 0);
        }
        pulse_status(1, 299, pulse_now() + 299000, 0, 0);
        assert([status.item.button.title isEqual:@" 04:59"]);
        assert([status.toggle.title isEqual:@"Pause"]);
        [status menuWillOpen:status.item.menu];
        assert(status.trackingTimer.valid);
        [status menuDidClose:status.item.menu];
        assert(!status.trackingTimer);
        pulse_status(2, 605, 0, 1, 0);
        assert([status.heading.title isEqual:@"Long break · Paused"]);
        assert([status.toggle.title isEqual:@"Resume"]);
        pulse_status(0, 7200, 0, 0, 1);
        assert([status.item.button.title isEqual:@" 120:00"]);
        assert(!status.toggle.enabled && !status.reset.enabled && !status.skip.enabled);
        pulse_status(0, 0, 0, 0, 2);
        assert([status.item.button.title isEqual:@" —"]);
        pulse_remove_status();
        assert(status == nil);
    }
    return 0;
}
