#pragma once

#include <ApplicationServices/ApplicationServices.h>
#include <IOKit/hidsystem/IOLLEvent.h>
#include <Carbon/Carbon.h>

typedef struct {
    CGKeyCode code;
    CGEventFlags family;
    CGEventFlags side;
} JTModifierKey;

static const JTModifierKey JTModifiers[] = {
    { kVK_Control, kCGEventFlagMaskControl, NX_DEVICELCTLKEYMASK },
    { kVK_RightControl, kCGEventFlagMaskControl, NX_DEVICERCTLKEYMASK },
    { kVK_Option, kCGEventFlagMaskAlternate, NX_DEVICELALTKEYMASK },
    { kVK_RightOption, kCGEventFlagMaskAlternate, NX_DEVICERALTKEYMASK },
    { kVK_Shift, kCGEventFlagMaskShift, NX_DEVICELSHIFTKEYMASK },
    { kVK_RightShift, kCGEventFlagMaskShift, NX_DEVICERSHIFTKEYMASK },
    { kVK_Command, kCGEventFlagMaskCommand, NX_DEVICELCMDKEYMASK },
    { kVK_RightCommand, kCGEventFlagMaskCommand, NX_DEVICERCMDKEYMASK },
};
#define JT_MODIFIER_COUNT (sizeof(JTModifiers) / sizeof(JTModifiers[0]))

static inline const JTModifierKey *JTModifierForCode(CGKeyCode code) {
    for (size_t i = 0; i < JT_MODIFIER_COUNT; i++)
        if (JTModifiers[i].code == code) return &JTModifiers[i];
    return NULL;
}
