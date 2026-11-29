#include <math.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>

#include "JTOneFixTapClassifier.h"
#include "JTMultiFingerGuard.h"

static int assertions;

static void Assert(bool condition, const char *message) {
    assertions++;
    if (!condition) {
        fprintf(stderr, "FAIL: %s\n", message);
        exit(1);
    }
}

static void Add(JTOneFixTapClassifier *classifier,
                float fixedX, float fixedY,
                float tapX, float tapY,
                bool leftHanded) {
    Assert(JTOneFixTapClassifierAddSample(
               classifier, 10, fixedX, fixedY, 20, tapX, tapY, leftHanded, 1),
           "a matching contact pair is accepted");
}

static JTAnchoredTapResult frame(JTAnchoredTap *state, const JTTapContact *contacts,
                                 int count, double time) {
    return JTAnchoredTapUpdate(state, contacts, count, time, 0.25, 0.6f, INFINITY,
                               true, false, 0);
}

static void testLightRightTap(void) {
    JTAnchoredTap state = {0};
    JTTapContact p[] = {{8, .40, .55, .7}, {12, .54, .41, .14}};
    frame(&state, p, 1, 0);
    Assert(!frame(&state, p, 2, .033).began, "one light sample alone is insufficient");
    Assert(frame(&state, p, 2, .041).began, "two stationary light samples arm an external tap");
    JTAnchoredTapResult lift = frame(&state, p, 1, .065);
    Assert(lift.ended && lift.direction == JTOneFixTapDirectionRight, "ring-finger lift triggers right");
    frame(&state, p, 2, .081);
    frame(&state, p, 2, .090);
    Assert(frame(&state, p, 1, .11).direction == JTOneFixTapDirectionRight,
           "anchor remains armed for a repeated tap with only one single-contact frame");
    frame(&state, p, 2, .13);
    p[1].x += .05f;
    Assert(!frame(&state, p, 2, .15).began &&
           frame(&state, p, 1, .17).direction == JTOneFixTapDirectionAmbiguous,
           "two-finger scrolling does not become a light tap");
    frame(&state, p, 0, .18);
    frame(&state, p, 2, .20);
    Assert(frame(&state, p, 1, .23).direction == JTOneFixTapDirectionAmbiguous,
           "simultaneous contacts do not establish a stationary anchor");
    p[1].size = .8;
    JTAnchoredTapUpdate(&state, p, 2, .30, .25, .6, .10, true, false, 0);
    Assert(frame(&state, p, 1, .35).direction == JTOneFixTapDirectionAmbiguous,
           "active drawing still reserves wide pairs");
}

int main(void) {
    testLightRightTap();
    JTMultiFingerGuard guard = {0};
    Assert(!JTMultiFingerGuardUpdate(&guard, 1, .15, 1, 0), "one contact alone is neutral");
    Assert(JTMultiFingerGuardUpdate(&guard, 3, .15, .5, .05), "isolated edge contact rejects a tap");
    Assert(JTMultiFingerGuardUpdate(&guard, 4, .16, .34, .08), "rejection persists through four fingers");
    Assert(JTMultiFingerGuardUpdate(&guard, 0, 1, 1, .1), "release cannot complete an aborted tap");
    Assert(!JTMultiFingerGuardUpdate(&guard, 3, .16, .24, 1), "coherent off-center taps remain eligible");
    Assert(!JTMultiFingerGuardUpdate(&guard, 4, .16, .24, 1.04), "a deliberate four-finger click is eligible");
    JTMultiFingerGuardUpdate(&guard, 0, 1, 1, 1.2);
    JTMultiFingerGuardUpdate(&guard, 1, .3, 1, 2);
    Assert(JTMultiFingerGuardUpdate(&guard, 3, .3, .36, 2.4), "resting contact before a chord rejects it");

    JTMultiFingerGuardUpdate(&guard, 0, 1, 1, 3);
    JTMultiFingerGuardUpdate(&guard, 1, .5, 1, 4);
    Assert(!JTMultiFingerGuardUpdate(&guard, 3, .42, .5, 4.3),
           "a deliberate center-anchored three-finger tap stays available");

    JTOneFixTapClassifier classifier =
        JT_ONE_FIX_TAP_CLASSIFIER_INITIALIZER;

    Assert(JTOneFixTapClassifierBegin(&classifier, 10, 20),
           "a valid fixed/tapping pair begins");
    Add(&classifier, 0.65f, 0.55f, 0.35f, 0.45f, false);
    Add(&classifier, 0.64f, 0.56f, 0.36f, 0.44f, false);
    Assert(JTOneFixTapClassifierDirection(&classifier) ==
               JTOneFixTapDirectionLeft,
           "stable left geometry resolves left");

    JTOneFixTapClassifierReset(&classifier);
    Assert(JTOneFixTapClassifierBegin(&classifier, 10, 20),
           "reset permits a new pair");
    Add(&classifier, 0.35f, 0.45f, 0.65f, 0.55f, false);
    Add(&classifier, 0.34f, 0.46f, 0.66f, 0.54f, false);
    Assert(JTOneFixTapClassifierDirection(&classifier) ==
               JTOneFixTapDirectionRight,
           "stable right geometry resolves right");

    JTOneFixTapClassifierReset(&classifier);
    JTOneFixTapClassifierBegin(&classifier, 10, 20);
    Add(&classifier, 0.65f, 0.55f, 0.35f, 0.45f, false);
    Add(&classifier, 0.64f, 0.56f, 0.36f, 0.44f, false);
    Add(&classifier, 0.50f, 0.50f, 0.51f, 0.50f, false);
    Assert(JTOneFixTapClassifierDirection(&classifier) ==
               JTOneFixTapDirectionLeft,
           "one small contradictory sample cannot reverse consensus");

    JTOneFixTapClassifierReset(&classifier);
    JTOneFixTapClassifierBegin(&classifier, 10, 20);
    Add(&classifier, 0.50f, 0.50f, 0.49f, 0.51f, false);
    Add(&classifier, 0.50f, 0.50f, 0.51f, 0.49f, false);
    Assert(JTOneFixTapClassifierDirection(&classifier) ==
               JTOneFixTapDirectionAmbiguous,
           "boundary jitter is discarded instead of guessed");

    JTOneFixTapClassifierReset(&classifier);
    JTOneFixTapClassifierBegin(&classifier, 10, 20);
    Add(&classifier, 0.65f, 0.55f, 0.35f, 0.45f, true);
    Assert(JTOneFixTapClassifierDirection(&classifier) ==
               JTOneFixTapDirectionRight,
           "left-handed mapping preserves the historical axis reversal");

    JTOneFixTapClassifierReset(&classifier);
    JTOneFixTapClassifierBegin(&classifier, 10, 20);
    Assert(JTOneFixTapClassifierAddSample(
               &classifier, 20, 0.35f, 0.45f,
               10, 0.65f, 0.55f, false, 1),
           "contact array reordering preserves identity");
    Assert(JTOneFixTapClassifierDirection(&classifier) ==
               JTOneFixTapDirectionLeft,
           "array reordering cannot reverse direction");

    JTOneFixTapClassifierReset(&classifier);
    JTOneFixTapClassifierBegin(&classifier, 10, 20);
    Assert(!JTOneFixTapClassifierAddSample(
               &classifier, 10, 0.65f, 0.55f,
               30, 0.35f, 0.45f, false, 1),
           "contact replacement invalidates the sequence");
    Assert(JTOneFixTapClassifierDirection(&classifier) ==
               JTOneFixTapDirectionAmbiguous,
           "an invalid sequence cannot dispatch a direction");

    JTOneFixTapClassifierReset(&classifier);
    JTOneFixTapClassifierBegin(&classifier, 10, 20);
    Assert(!JTOneFixTapClassifierAddSample(
               &classifier, 10, NAN, 0.55f,
               20, 0.35f, 0.45f, false, 1),
           "invalid geometry is fail-closed");
    Assert(JTOneFixTapClassifierDirection(NULL) ==
               JTOneFixTapDirectionAmbiguous,
           "a null classifier is ambiguous");
    Assert(!JTOneFixTapClassifierBegin(NULL, 10, 20),
           "a null classifier cannot begin");

    JTOneFixTapClassifierBegin(&classifier, 10, 20);
    JTOneFixTapClassifierAddSample(&classifier, 10, .4, .6, 20, .55, .45, false, 0);
    Assert(JTOneFixTapClassifierDirection(&classifier) == JTOneFixTapDirectionRight,
           "a staggered ring finger to the right resolves on a horizontal external pad");

    JTOneFixTapClassifierBegin(&classifier, 10, 20);
    JTOneFixTapClassifierAddSample(&classifier, 10, .5, .6, 20, .51, .45, false, tan(-65 * 3.14159265 / 180));
    Assert(JTOneFixTapClassifierDirection(&classifier) == JTOneFixTapDirectionRight,
           "a steep downward ring-finger posture resolves on the calibrated axis");
    JTOneFixTapClassifierBegin(&classifier, 10, 20);
    JTOneFixTapClassifierAddSample(&classifier, 10, .5, .6, 20, .49, .45, true, tan(65 * 3.14159265 / 180));
    Assert(JTOneFixTapClassifierDirection(&classifier) == JTOneFixTapDirectionRight,
           "left-handed coordinate mirroring preserves the physical calibrated slope");

    printf("one-fix tap classifier tests passed (%d assertions)\n",
           assertions);
    return 0;
}
