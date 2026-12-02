#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

#include "JTKeyboardEvent.h"

static int assertions;

static void Assert(bool condition, const char *message) {
    assertions++;
    if (!condition) {
        fprintf(stderr, "FAIL: %s\n", message);
        exit(1);
    }
}

int main(void) {
    CGEventFlags flags = JTKeyboardEventModifierFlags(
        true, true, false, true);
    Assert((flags & kCGEventFlagMaskShift) != 0,
           "shift is represented in event flags");
    Assert((flags & kCGEventFlagMaskControl) != 0,
           "control is represented in event flags");
    Assert((flags & kCGEventFlagMaskAlternate) == 0,
           "an unused option modifier stays clear");
    Assert((flags & kCGEventFlagMaskCommand) != 0,
           "command is represented in event flags");

    CGEventRef down = JTKeyboardEventCreate(48, true, flags);
    CGEventRef up = JTKeyboardEventCreate(48, false, flags);
    Assert(down != NULL && up != NULL, "keyboard events are created");
    Assert(CGEventGetType(down) == kCGEventKeyDown,
           "the down event has the correct type");
    Assert(CGEventGetType(up) == kCGEventKeyUp,
           "the up event has the correct type");
    Assert(CGEventGetIntegerValueField(down, kCGKeyboardEventKeycode) == 48,
           "the event preserves its key code");
    Assert((CGEventGetFlags(down) & flags) == flags,
           "the event preserves modifier flags");

    Assert(JTKeyboardEventResolvedTargetPID(
               JTKeyboardEventDeliveryTargetApplication, 1234) == 1234,
           "built-in app commands preserve their resolved target PID");
    Assert(JTKeyboardEventResolvedTargetPID(
               JTKeyboardEventDeliveryUserSession, 1234) == 0,
           "user shortcuts remain session-wide even when an app PID exists");
    Assert(JTKeyboardEventResolvedTargetPID(
               JTKeyboardEventDeliveryTargetApplication, 0) == 0,
           "an unresolved app safely falls back to session delivery");

    JTKeyboardEventStroke targeted[JT_KEYBOARD_EVENT_MAX_CHORD_STROKES];
    size_t targetedCount = JTKeyboardEventBuildStrokePlan(
        48, kCGEventFlagMaskCommand,
        JTKeyboardEventDeliveryTargetApplication, targeted,
        JT_KEYBOARD_EVENT_MAX_CHORD_STROKES);
    Assert(targetedCount == 2,
           "targeted app commands retain a compact key pair");
    Assert(targeted[0].keyDown && !targeted[1].keyDown,
           "targeted app key down and up remain paired");
    Assert(targeted[0].flags == kCGEventFlagMaskCommand &&
               targeted[1].flags == kCGEventFlagMaskCommand,
           "targeted app key pair carries its modifier flags");

    JTKeyboardEventStroke session[JT_KEYBOARD_EVENT_MAX_CHORD_STROKES];
    size_t sessionCount = JTKeyboardEventBuildStrokePlan(
        48, kCGEventFlagMaskCommand,
        JTKeyboardEventDeliveryUserSession, session,
        JT_KEYBOARD_EVENT_MAX_CHORD_STROKES);
    Assert(sessionCount == 4,
           "Command-Tab session delivery has a full four-stroke lifecycle");
    Assert(session[0].keyCode == 55 && session[0].keyDown &&
               (session[0].flags & kCGEventFlagMaskCommand) != 0,
           "Command is pressed before Tab");
    Assert(session[1].keyCode == 48 && session[1].keyDown &&
               session[2].keyCode == 48 && !session[2].keyDown,
           "Tab down and up occur while Command is active");
    Assert(session[3].keyCode == 55 && !session[3].keyDown &&
               session[3].flags == 0,
           "Command is explicitly released after Tab");

    CGKeyCode leftOption[] = {58};
    size_t optionBackslash = JTKeyboardEventBuildOrderedPlan(42,
        kCGEventFlagMaskAlternate, JTKeyboardEventDeliveryUserSession, leftOption, 1,
        session, JT_KEYBOARD_EVENT_MAX_CHORD_STROKES);
    Assert(optionBackslash == 4 && session[0].keyCode == 58 && session[0].keyDown &&
           session[1].keyCode == 42 && session[1].keyDown &&
           session[2].keyCode == 42 && !session[2].keyDown &&
           session[3].keyCode == 58 && !session[3].keyDown && !session[3].flags,
           "left Option and backslash have a complete ordered lifecycle");
    Assert(session[1].flags == (kCGEventFlagMaskAlternate | 0x20) &&
           session[1].flags == session[2].flags,
           "both backslash edges carry left Option, never right Option");
    CGKeyCode recorded[] = {61, 59};
    size_t voiceCount = JTKeyboardEventBuildOrderedPlan(49,
        kCGEventFlagMaskAlternate | kCGEventFlagMaskControl,
        JTKeyboardEventDeliveryUserSession, recorded, 2, session,
        JT_KEYBOARD_EVENT_MAX_CHORD_STROKES);
    Assert(voiceCount == 6 && session[0].keyCode == 61 && session[1].keyCode == 59 &&
           session[2].keyCode == 49 && session[3].keyCode == 49 &&
           session[4].keyCode == 59 && session[5].keyCode == 61 && !session[5].flags,
           "right Option then Control then Space releases in reverse order");
    CGEventRef modifier = JTKeyboardEventCreate(61, true, session[0].flags);
    Assert(CGEventGetType(modifier) == kCGEventFlagsChanged &&
           (CGEventGetFlags(modifier) & 0x40), "listeners see a right Option flags change");
    CFRelease(modifier);

    for (size_t i = 0; i < 2; i++) {
        CGKeyCode key = i ? 63 : 61;
        CGEventFlags mask = i ? kCGEventFlagMaskSecondaryFn : kCGEventFlagMaskAlternate | 0x40;
        size_t count = JTKeyboardEventBuildStrokePlan(key, 0, JTKeyboardEventDeliveryUserSession,
                                                       session, JT_KEYBOARD_EVENT_MAX_CHORD_STROKES);
        Assert(count == 2 && session[0].flags == mask && session[1].flags == 0,
               "standalone modifier has distinct press and release flags");
        CGEventRef e = JTKeyboardEventCreate(key, true, session[0].flags);
        Assert(CGEventGetType(e) == kCGEventFlagsChanged && CGEventGetFlags(e) == mask,
               "Fn and right Option use physical modifier event types");
        CFRelease(e);
    }

    CGEventFlags screenshotFlags = JTKeyboardEventModifierFlags(
        true, true, false, true);
    size_t screenshotCount = JTKeyboardEventBuildStrokePlan(
        21, screenshotFlags, JTKeyboardEventDeliveryUserSession,
        session, JT_KEYBOARD_EVENT_MAX_CHORD_STROKES);
    Assert(screenshotCount == 8,
           "three-modifier Screenshot shortcut has a complete lifecycle");
    Assert(session[screenshotCount - 1].flags == 0,
           "every Screenshot modifier is released at the end");

    size_t required = JTKeyboardEventBuildStrokePlan(
        48, screenshotFlags, JTKeyboardEventDeliveryUserSession,
        NULL, 0);
    Assert(required == 8,
           "the planner reports required capacity without writing");

    JTKeyboardEventPost(NULL, JTKeyboardEventDeliveryUserSession, 0);
    JTKeyboardEventPost(NULL, JTKeyboardEventDeliveryTargetApplication, 1234);
    CFRelease(down);
    CFRelease(up);
    printf("keyboard event tests passed (%d assertions)\n", assertions);
    return 0;
}
