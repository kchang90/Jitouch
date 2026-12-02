#include "JTKeyboardEvent.h"

#include <stddef.h>

#include "JTModifierKeys.h"

CGEventFlags JTKeyboardEventModifierFlags(bool shiftDown,
                                          bool controlDown,
                                          bool optionDown,
                                          bool commandDown) {
    CGEventFlags flags = 0;
    if (shiftDown) flags |= kCGEventFlagMaskShift;
    if (controlDown) flags |= kCGEventFlagMaskControl;
    if (optionDown) flags |= kCGEventFlagMaskAlternate;
    if (commandDown) flags |= kCGEventFlagMaskCommand;
    return flags;
}

CGEventRef JTKeyboardEventCreate(CGKeyCode keyCode,
                                 bool keyDown,
                                 CGEventFlags flags) {
    CGEventRef event = CGEventCreateKeyboardEvent(NULL, keyCode, keyDown);
    if (event != NULL) {
        if (JTModifierForCode(keyCode) || keyCode == kVK_Function) CGEventSetType(event, kCGEventFlagsChanged);
        CGEventSetFlags(event, flags);
    }
    return event;
}

pid_t JTKeyboardEventResolvedTargetPID(JTKeyboardEventDelivery delivery,
                                       pid_t targetPID) {
    if (delivery == JTKeyboardEventDeliveryTargetApplication &&
        targetPID > 0) {
        return targetPID;
    }
    return 0;
}

size_t JTKeyboardEventBuildStrokePlan(
    CGKeyCode keyCode,
    CGEventFlags flags,
    JTKeyboardEventDelivery delivery,
    JTKeyboardEventStroke *strokes,
    size_t capacity) {
    return JTKeyboardEventBuildOrderedPlan(keyCode, flags, delivery, NULL, 0, strokes, capacity);
}

size_t JTKeyboardEventBuildOrderedPlan(
    CGKeyCode keyCode, CGEventFlags flags, JTKeyboardEventDelivery delivery,
    const CGKeyCode *order, size_t length,
    JTKeyboardEventStroke *strokes, size_t capacity) {
    const JTModifierKey *keys[JT_MODIFIER_COUNT];
    size_t modifiers = 0;
    CGEventFlags sides = 0, families = 0;
    if (delivery == JTKeyboardEventDeliveryUserSession) {
        for (size_t i = 0; order && i < length; i++) {
            const JTModifierKey *key = JTModifierForCode(order[i]);
            if (key && (flags & key->family) && !(sides & key->side)) {
                keys[modifiers++] = key;
                sides |= key->side;
                families |= key->family;
            }
        }
        // Old assignments only have aggregate flags. Use their side bits
        // when present, otherwise the first (left) key in each family.
        for (size_t i = 0; i < JT_MODIFIER_COUNT; i += 2) {
            const JTModifierKey *left = &JTModifiers[i], *right = left + 1;
            if (!(flags & left->family) || (families & left->family)) continue;
            keys[modifiers++] = flags & right->side ? right : left;
        }
    }
    size_t required = 2 + modifiers * 2;
    if (!strokes || capacity < required) return required;
    size_t count = 0;
    CGEventFlags active = delivery == JTKeyboardEventDeliveryUserSession ? 0 : flags;
    for (size_t i = 0; i < modifiers; i++) {
        active |= keys[i]->family | keys[i]->side;
        strokes[count++] = (JTKeyboardEventStroke){ keys[i]->code, true, active };
    }
    const JTModifierKey *mainModifier = JTModifierForCode(keyCode);
    CGEventFlags mainMask = mainModifier ? mainModifier->family | mainModifier->side :
                            keyCode == kVK_Function ? kCGEventFlagMaskSecondaryFn : 0;
    strokes[count++] = (JTKeyboardEventStroke){ keyCode, true, active | mainMask };
    strokes[count++] = (JTKeyboardEventStroke){ keyCode, false, active };
    for (size_t i = modifiers; i > 0; i--) {
        active = 0;
        for (size_t j = 0; j + 1 < i; j++) active |= keys[j]->family | keys[j]->side;
        strokes[count++] = (JTKeyboardEventStroke){ keys[i-1]->code, false, active };
    }
    return count;
}

void JTKeyboardEventPost(CGEventRef event,
                         JTKeyboardEventDelivery delivery,
                         pid_t targetPID) {
    if (event == NULL) return;
    pid_t resolvedPID =
        JTKeyboardEventResolvedTargetPID(delivery, targetPID);
    if (resolvedPID > 0) {
        CGEventPostToPid(resolvedPID, event);
    } else {
        CGEventPost(kCGHIDEventTap, event);
    }
}
