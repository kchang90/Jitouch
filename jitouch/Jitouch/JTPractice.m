#import "JTPractice.h"
#import <os/lock.h>
#import <stdatomic.h>
#import <math.h>

static atomic_uint generation;
static atomic_bool active;
static NSString *context;
static NSNumber *angle;
static os_unfair_lock lock = OS_UNFAIR_LOCK_INIT;
static JTPosture posture;
static struct FrameState { int count; double start, lastUpdate; } frames[2];

unsigned JTPracticeGeneration(void) { return atomic_load(&generation); }
BOOL JTPracticeActive(void) { return atomic_load(&active); }
void JTPracticeContext(NSString *application) {
    @synchronized(NSProcessInfo.processInfo) {
        [context release];
        context = [application copy];
        atomic_fetch_add(&generation, 1);
    }
}
NSString *JTPracticeApplication(void) {
    @synchronized(NSProcessInfo.processInfo) { return [[context retain] autorelease]; }
}
void JTPracticeOpen(NSString *application) {
    JTPracticeRelease();
    JTPracticeContext(application);
    atomic_store(&active, true);
}
void JTPracticeClose(void) {
    atomic_store(&active, false);
    atomic_fetch_add(&generation, 1);
    JTPracticeRelease();
    JTPracticeAngle(nil);
}
void JTPracticeAngle(NSNumber *degrees) {
    @synchronized(NSProcessInfo.processInfo) { [angle release]; angle = [degrees copy]; }
}
double JTPracticeSlope(double original, BOOL leftHanded) {
    if (!JTPracticeActive()) return original;
    @synchronized(NSProcessInfo.processInfo) {
        return angle ? tan(angle.doubleValue * M_PI / 180) * (leftHanded ? -1 : 1) : original;
    }
}
JTPosture JTCurrentPosture(void) {
    os_unfair_lock_lock(&lock);
    JTPosture value = posture;
    os_unfair_lock_unlock(&lock);
    return value;
}
NSDictionary *JTPostureInfo(JTPosture s) {
    return @{@"count": @(s.count), @"edge": @(s.edge), @"gap": @(s.gap),
             @"delay": @(s.delay), @"builtin": @(s.builtin)};
}
BOOL JTPostureBlocked(NSDictionary *command, JTPosture s, NSString *gesture) {
    if (s.builtin && s.count >= 3 && [command[@"TouchPatterns"] isKindOfClass:NSArray.class]) {
        for (id pattern in command[@"TouchPatterns"]) {
            if (![pattern isKindOfClass:NSDictionary.class] || ![pattern[@"enabled"] boolValue] ||
                s.count != [pattern[@"count"] intValue] ||
                (pattern[@"gesture"] && ![pattern[@"gesture"] isEqual:gesture])) continue;
            if (fabs(s.edge-[pattern[@"edge"] doubleValue]) <= 0.055 &&
                fabs(s.gap-[pattern[@"gap"] doubleValue]) <= 0.065 &&
                fabs(s.delay-[pattern[@"delay"] doubleValue]) <= 0.09) return YES;
        }
    }
    NSDictionary *rule = command[@"TouchRule"];
    if (!s.builtin || s.count < 3 || ![rule isKindOfClass:NSDictionary.class] ||
        ![rule[@"enabled"] boolValue] || [rule[@"count"] intValue] != s.count) return NO;
    NSString *field = rule[@"field"];
    if (![@[@"edge", @"gap", @"delay"] containsObject:field] ||
        ![rule[@"limit"] isKindOfClass:NSNumber.class]) return NO;
    double value = [field isEqual:@"edge"] ? s.edge : [field isEqual:@"gap"] ? s.gap : s.delay;
    return [rule[@"below"] boolValue] ? value < [rule[@"limit"] doubleValue] :
                                         value > [rule[@"limit"] doubleValue];
}
static void publish(NSDictionary *event) {
    unsigned session = JTPracticeGeneration();
    dispatch_async(dispatch_get_main_queue(), ^{
        if (JTPracticeActive() && session == JTPracticeGeneration())
            [[NSNotificationCenter defaultCenter] postNotificationName:@"JTPracticeEvent" object:nil userInfo:event];
    });
}
void JTPracticeReport(NSString *gesture, int device, NSString *phase, double amount) {
    if (!JTPracticeActive()) return;
    publish(@{@"gesture":[[gesture copy] autorelease], @"device":@(device), @"phase":phase, @"amount":@(amount),
              @"posture":JTPostureInfo(JTCurrentPosture())});
}
void JTContactFrame(int device, BOOL builtin, const float *x, const float *y, int count, double time) {
    if (device < 0 || device > 1) return;
    BOOL testing = JTPracticeActive();
    os_unfair_lock_lock(&lock);
    struct FrameState *state = &frames[device];
    int previous = state->count;
    if ((!previous || (!device && posture.builtin != builtin)) && count) {
        state->start = time;
        if (!device) posture = (JTPosture){ .builtin = builtin };
    }
    if (!device && count > posture.count) {
        float first = 1, second = 1;
        for (int i = 0; i < count; ++i) {
            if (x[i] < first) { second = first; first = x[i]; }
            else if (x[i] < second) second = x[i];
        }
        posture = (JTPosture){count, first, second-first, time-state->start, builtin};
    }
    state->count = count;
    BOOL emit = testing && (previous != count || (count && time-state->lastUpdate > 0.05));
    if (emit) state->lastUpdate = time;
    JTPosture snapshot = posture;
    os_unfair_lock_unlock(&lock);
    if (!emit) return;
    NSMutableArray *points = [NSMutableArray array];
    for (int i = 0; i < count; ++i) [points addObject:@[@(x[i]), @(y[i])]];
    publish(@{@"phase": count ? @"touch" : @"lift", @"device":@(device), @"points":points,
              @"posture":JTPostureInfo(snapshot), @"builtin":@(builtin)});
}

static NSMutableArray *recent;
static void expireRecent(double now) {
    while (recent.count && (now - [recent.firstObject[@"uptime"] doubleValue] >= 180 ||
          [recent.firstObject[@"date"] timeIntervalSinceNow] <= -180))
        [recent removeObjectAtIndex:0];
}
static BOOL expiryScheduled;
static void scheduleExpiry(void) {
    if (expiryScheduled || !recent.count) return;
    expiryScheduled = YES;
    double delay = MAX(0.01,180 + [recent.firstObject[@"date"] timeIntervalSinceNow]);
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(delay*NSEC_PER_SEC)),dispatch_get_main_queue(),^{
        @synchronized([NSDate class]) {
            expiryScheduled = NO;
            expireRecent(NSProcessInfo.processInfo.systemUptime);
            scheduleExpiry();
        }
    });
}
NSArray *JTRecentGestures(void) {
    @synchronized([NSDate class]) {
        expireRecent(NSProcessInfo.processInfo.systemUptime);
        return recent ? [recent.reverseObjectEnumerator allObjects] : @[];
    }
}
NSDictionary *JTBindingIdentity(NSDictionary *binding) {
    NSMutableDictionary *identity = [NSMutableDictionary dictionary];
    for (NSString *key in @[@"Gesture", @"Command", @"IsAction", @"KeyCode", @"ModifierFlags",
                             @"ModifierKeyOrder", @"HoldShortcut", @"KeepShortcutFocus", @"OpenURL", @"OpenFilePath"]) {
        if (binding[key]) identity[key] = binding[key];
    }
    return identity;
}

void JTRecordGesture(NSDictionary *binding, NSString *gesture, int device, NSString *application, JTPosture sample, BOOL blocked) {
    if (JTPracticeActive() || !binding || ![binding[@"Enable"] boolValue]) return;
    @synchronized([NSDate class]) {
        if (!recent) recent = [[NSMutableArray alloc] init];
        double now = NSProcessInfo.processInfo.systemUptime;
        expireRecent(now);
        NSString *scope = binding[@"JTBindingScope"] ?: @"All Applications";
        NSDictionary *entry = @{@"id":NSUUID.UUID.UUIDString, @"date":NSDate.date, @"uptime":@(now),
            @"scope":scope, @"app":application ?: scope, @"gesture":gesture, @"binding":binding[@"Gesture"] ?: gesture,
            @"action":binding[@"Command"] ?: @"", @"bindingIdentity": JTBindingIdentity(binding), @"device":@(device), @"blocked":@(blocked),
            @"posture":JTPostureInfo(sample)};
        [recent addObject:entry];
        scheduleExpiry();
        if (recent.count > 4096) [recent removeObjectAtIndex:0];
    }
}
