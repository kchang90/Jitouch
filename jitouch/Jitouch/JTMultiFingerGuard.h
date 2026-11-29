#pragma once
#include <stdbool.h>

// Contact-callback state for the built-in pad. Rejection covers the release
// frames too, so removing a palm cannot finish an already armed tap.
typedef struct {
    double firstTouch;
    int peak;
    bool rejected;
    bool beganNearEdge;
} JTMultiFingerGuard;

static inline bool JTMultiFingerGuardUpdate(JTMultiFingerGuard *state, int count,
                                            float outer, float next, double time) {
    if (!count) {
        bool rejected = state->rejected;
        *state = (JTMultiFingerGuard){0};
        return rejected;
    }
    if (!state->peak) {
        state->firstTouch = time;
        state->beganNearEdge = outer < 0.34f;
    }
    if (count >= 3 && count <= 4) {
        bool lateArrival = state->beganNearEdge && count > state->peak && time - state->firstTouch > 0.16;
        bool separateHand = outer < 0.30f && next - outer > 0.23f;
        if (lateArrival || separateHand) state->rejected = true;
    }
    if (count > state->peak) state->peak = count;
    return state->rejected;
}
