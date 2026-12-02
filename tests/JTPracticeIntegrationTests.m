// Exercise the actual click callback and sender, with only keyboard delivery replaced.
#import "../jitouch/Jitouch/Gesture.m"
#import "../jitouch/Jitouch/JTPractice.m"

CursorWindow *cursorWindow;
CGKeyCode keyMap[128];
static NSMutableArray *edges;
void JTTestPost(CGEventRef e, JTKeyboardEventDelivery delivery, pid_t pid) {
    [edges addObject:@[@(CGEventGetIntegerValueField(e,kCGKeyboardEventKeycode)),
                       @(CGEventGetType(e)), @(CGEventGetFlags(e))]];
}

static void pointer(CGEventType type) {
    CGEventRef event = CGEventCreateMouseEvent(NULL,type,CGPointZero,kCGMouseButtonLeft);
    assert(!CGEventCallback(NULL,type,event,NULL));
    CFRelease(event);
}

int main(void) {
    @autoreleasepool {
        NSDictionary *binding = @{@"Gesture":@"Four-Finger Click",@"Command":@"Fn",
            @"IsAction":@NO,@"KeyCode":@63,@"ModifierFlags":@0,@"Enable":@YES,@"HoldShortcut":@YES};
        [Settings loadSettings2:@{@"TrackpadCommands":@[@{@"Application":@"All Applications",
            @"Gestures":@[binding]}],@"MagicMouseCommands":@[],@"RecognitionCommands":@[]}];
        keyUtil = [KeyUtility new]; edges = [NSMutableArray array];
        atomic_store(&trackpadClickContacts,4);
        pointer(kCGEventLeftMouseDown);
        assert(edges.count == 1 && [edges[0][0] intValue] == 63 &&
               [edges[0][1] intValue] == kCGEventFlagsChanged &&
               [edges[0][2] unsignedLongLongValue] == kCGEventFlagMaskSecondaryFn);
        pointer(kCGEventLeftMouseDragged);
        assert(edges.count == 1);
        pointer(kCGEventLeftMouseUp);
        assert(edges.count == 2 && [edges[1][2] intValue] == 0);

        NSDictionary *chord = @{@"KeyCode":@42,@"ModifierFlags":@(kCGEventFlagMaskAlternate),
                                @"ModifierKeyOrder":@[@61]};
        [edges removeAllObjects];
        assert([keyUtil beginHeldShortcut:chord] && edges.count == 2);
        assert([edges[0][0] intValue] == 61 && [edges[1][1] intValue] == kCGEventKeyDown);
        JTPracticeRelease();
        JTPracticeRelease();
        assert(edges.count == 4 && [edges[2][1] intValue] == kCGEventKeyUp &&
               [edges[3][0] intValue] == 61 && [edges[3][2] intValue] == 0);

        [edges removeAllObjects];
        NSMutableArray *phases = [NSMutableArray array];
        id token = [NSNotificationCenter.defaultCenter addObserverForName:@"JTPracticeEvent"
            object:nil queue:nil usingBlock:^(NSNotification *n) { [phases addObject:n.userInfo[@"phase"]]; }];
        JTPracticeOpen(@"All Applications");
        pointer(kCGEventLeftMouseDown);
        pointer(kCGEventLeftMouseUp);
        [NSRunLoop.currentRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.03]];
        assert(([phases isEqual:@[@"press",@"release"]]) && !edges.count);
        JTPracticeKey(binding,YES); assert(edges.count == 1);
        JTPracticeClose(); assert(edges.count == 2 && [edges.lastObject[2] intValue] == 0);
        [NSNotificationCenter.defaultCenter removeObserver:token];

        float x[] = {.1,.55,.65,.75}, y[] = {.4,.5,.5,.5};
        JTContactFrame(0,YES,x,y,1,1);
        JTContactFrame(0,YES,x,y,4,1.25);
        JTContactFrame(0,YES,x,y,0,1.3);
        JTPosture sample = JTCurrentPosture();
        NSDictionary *rule = @{@"TouchRule":@{@"field":@"delay",@"limit":@0.14,@"below":@NO,
                                              @"enabled":@YES,@"count":@4}};
        assert(sample.count == 4 && JTPostureBlocked(rule,sample,@"Four-Finger Click") && !JTPostureBlocked(binding,sample,@"Four-Finger Click"));
        JTContactFrame(0,YES,x,y,4,2); assert(!JTPostureBlocked(rule,JTCurrentPosture(),@"Four-Finger Click"));
        JTContactFrame(0,YES,x,y,0,2.1);
        JTContactFrame(0,NO,x,y,1,3);
        JTContactFrame(0,NO,x,y,4,3.25); assert(!JTPostureBlocked(rule,JTCurrentPosture(),@"Four-Finger Click"));
        NSDictionary *entry = JTRecentGestures().lastObject;
        assert([entry[@"scope"] isEqual:@"All Applications"] && [entry[@"binding"] isEqual:@"Four-Finger Click"]);
        assert(JTRecentGestures().count == 1); // rehearsal did not log a real activation
        assert([entry[@"bindingIdentity"] isEqual:JTBindingIdentity(binding)]);
        NSMutableDictionary *changed = [[binding mutableCopy] autorelease];
        changed[@"KeyCode"] = @42;
        assert(![entry[@"bindingIdentity"] isEqual:JTBindingIdentity(changed)]);
        NSMutableDictionary *old = [[entry mutableCopy] autorelease];
        old[@"uptime"] = @(NSProcessInfo.processInfo.systemUptime - 181);
        [recent insertObject:old atIndex:0];
        assert(JTRecentGestures().count == 1);
        old[@"uptime"] = @(NSProcessInfo.processInfo.systemUptime);
        old[@"date"] = [NSDate dateWithTimeIntervalSinceNow:-181];
        [recent insertObject:old atIndex:0];
        assert(JTRecentGestures().count == 1);
        JTPosture bad = {4,.15,.27,.26,YES};
        NSMutableDictionary *pattern = [JTPostureInfo(bad) mutableCopy];
        pattern[@"enabled"] = @YES;
        NSDictionary *protected = @{@"TouchPatterns":@[pattern]};
        assert(JTPostureBlocked(protected,bad,@"Four-Finger Click"));
        pattern[@"gesture"] = @"Four-Finger Click";
        assert(!JTPostureBlocked(protected,bad,@"Four-Finger Tap"));
        bad.gap = .1; assert(!JTPostureBlocked(protected,bad,@"Four-Finger Click"));
        bad.gap = .27; bad.builtin = NO; assert(!JTPostureBlocked(protected,bad,@"Four-Finger Click"));
        bad.builtin = YES; pattern[@"enabled"] = @NO; assert(!JTPostureBlocked(protected,bad,@"Four-Finger Click"));
        [pattern release];
        [keyUtil release]; keyUtil = nil;
        puts("PASS: physical click lifecycle, Fn flags, ordered chord cancellation, rehearsal isolation and per-binding posture");
    }
    return 0;
}
