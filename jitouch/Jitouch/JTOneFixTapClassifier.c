#include "JTOneFixTapClassifier.h"

#include <math.h>
#include <stddef.h>

/* Normalized trackpad coordinates. These thresholds reject a finger pair
 * lying almost exactly on the historical hand-axis decision boundary.
 */
static const double kMinimumMeanProjection = 0.02;
static const double kMinimumConsistency = 0.60;
static const double kMaximumSampleProjection = 0.50;

void JTOneFixTapClassifierReset(JTOneFixTapClassifier *classifier) {
    if (classifier == NULL) return;
    classifier->fixedContactID = -1;
    classifier->tappingContactID = -1;
    classifier->signedProjectionSum = 0.0;
    classifier->absoluteProjectionSum = 0.0;
    classifier->sampleCount = 0;
    classifier->invalid = false;
}

bool JTOneFixTapClassifierBegin(JTOneFixTapClassifier *classifier,
                                int fixedContactID,
                                int tappingContactID) {
    if (classifier == NULL || fixedContactID < 0 || tappingContactID < 0 ||
        fixedContactID == tappingContactID) {
        return false;
    }
    JTOneFixTapClassifierReset(classifier);
    classifier->fixedContactID = fixedContactID;
    classifier->tappingContactID = tappingContactID;
    return true;
}

bool JTOneFixTapClassifierAddSample(JTOneFixTapClassifier *classifier,
                                    int firstContactID,
                                    float firstX,
                                    float firstY,
                                    int secondContactID,
                                    float secondX,
                                    float secondY,
                                    bool leftHanded, double slope) {
    if (classifier == NULL || classifier->invalid ||
        classifier->fixedContactID < 0 || classifier->tappingContactID < 0 ||
        !isfinite(firstX) || !isfinite(firstY) ||
        !isfinite(secondX) || !isfinite(secondY)) {
        if (classifier != NULL) classifier->invalid = true;
        return false;
    }

    double fixedX;
    double fixedY;
    double tappingX;
    double tappingY;
    if (firstContactID == classifier->fixedContactID &&
        secondContactID == classifier->tappingContactID) {
        fixedX = firstX;
        fixedY = firstY;
        tappingX = secondX;
        tappingY = secondY;
    } else if (secondContactID == classifier->fixedContactID &&
               firstContactID == classifier->tappingContactID) {
        fixedX = secondX;
        fixedY = secondY;
        tappingX = firstX;
        tappingY = firstY;
    } else {
        classifier->invalid = true;
        return false;
    }

    /* This is algebraically equivalent to the legacy midpoint comparison,
     * projected onto the user's hand axis, but it is accumulated while both
     * contacts are present instead of recomputed from a drifting release.
     */
    // On an external pad the user can align the decision axis to their
    // posture. A horizontal axis ignores finger length and vertical stagger.
    double projection = ((fixedX - tappingX) + slope * (fixedY - tappingY)) / fmax(1.0, fabs(slope));
    if (leftHanded) projection = -projection;
    if (projection > kMaximumSampleProjection) {
        projection = kMaximumSampleProjection;
    } else if (projection < -kMaximumSampleProjection) {
        projection = -kMaximumSampleProjection;
    }
    classifier->signedProjectionSum += projection;
    classifier->absoluteProjectionSum += fabs(projection);
    classifier->sampleCount++;
    return true;
}

JTOneFixTapDirection JTOneFixTapClassifierDirection(
    const JTOneFixTapClassifier *classifier) {
    if (classifier == NULL || classifier->invalid ||
        classifier->sampleCount == 0 ||
        classifier->absoluteProjectionSum <= 0.0) {
        return JTOneFixTapDirectionAmbiguous;
    }

    double mean = classifier->signedProjectionSum /
                  (double)classifier->sampleCount;
    double consistency = fabs(classifier->signedProjectionSum) /
                         classifier->absoluteProjectionSum;
    if (fabs(mean) < kMinimumMeanProjection ||
        consistency < kMinimumConsistency) {
        return JTOneFixTapDirectionAmbiguous;
    }
    return mean > 0.0 ? JTOneFixTapDirectionLeft
                      : JTOneFixTapDirectionRight;
}

enum { AwaitAnchor, AnchorDown, TrackingPair, RejectPair };

static double distanceSquared(JTTapContact a, JTTapContact b) {
    double dx = a.x - b.x, dy = a.y - b.y;
    return dx * dx + dy * dy;
}

JTAnchoredTapResult JTAnchoredTapUpdate(JTAnchoredTap *state, const JTTapContact *contacts,
    int count, double time, double tapDuration, float sizeThreshold, float drawingLimit,
    bool external, bool leftHanded, double slope) {
    JTAnchoredTapResult result = {0};
    if (count != 2) {
        result.ended = state->owned;
        bool sameAnchor = count == 1 && state->phase != AwaitAnchor &&
                          contacts[0].id == state->anchorID;
        if (sameAnchor && state->phase == TrackingPair && state->owned &&
            time - state->pairTime <= tapDuration)
            result.direction = JTOneFixTapClassifierDirection(&state->direction);

        state->owned = false;
        state->phase = count == 1 ? AnchorDown : AwaitAnchor;
        if (count == 1 && !sameAnchor) {
            state->anchorTime = time;
            state->anchorID = contacts[0].id;
        }
        return result;
    }
    if (state->phase != AnchorDown && state->phase != TrackingPair) return result;
    int index = contacts[0].id == state->anchorID ? 0 : 1;
    JTTapContact anchor = contacts[index], tap = contacts[1 - index];
    if (state->phase == AnchorDown) {
        double minimumRest = external ? 0.020 : 0.060;
        if (anchor.id != state->anchorID || time - state->anchorTime < minimumRest ||
            distanceSquared(anchor, tap) >= 0.15 || fabs(anchor.x - tap.x) > drawingLimit ||
            !JTOneFixTapClassifierBegin(&state->direction, anchor.id, tap.id)) {
            state->phase = RejectPair;
            return result;
        }
        state->anchorStart = anchor;
        state->tapStart = tap;
        state->pairTime = time;
        state->phase = TrackingPair;
    }
    if (time - state->pairTime > tapDuration ||
        distanceSquared(anchor, state->anchorStart) > 0.001 ||
        distanceSquared(tap, state->tapStart) > 0.001 ||
        !JTOneFixTapClassifierAddSample(&state->direction, anchor.id, anchor.x, anchor.y,
                                        tap.id, tap.x, tap.y, leftHanded, slope)) {
        state->phase = RejectPair;
        result.ended = state->owned;
        state->owned = false;
        return result;
    }
    // A small ring-finger contact can stay below the pressure/area threshold
    // throughout a tap. Require repeated stationary samples in that case.
    bool stableLightTap = external && state->direction.sampleCount >= 2 &&
                          tap.size > 0 && JTOneFixTapClassifierDirection(&state->direction)
                                               != JTOneFixTapDirectionAmbiguous;
    if (!state->owned && (tap.size > sizeThreshold || stableLightTap)) {
        state->owned = true;
        result.began = true;
    }
    return result;
}
