#import "JTShortcutRecorderField.h"
#import "../../jitouch/Jitouch/JTModifierKeys.h"

#import <ApplicationServices/ApplicationServices.h>

static NSUInteger JTDeviceIndependentRawCGFlags(CGEventFlags flags) {
    return flags & (kCGEventFlagMaskShift |
                    kCGEventFlagMaskControl |
                    kCGEventFlagMaskAlternate |
                    kCGEventFlagMaskCommand);
}

static NSString *JTKeyName(CGKeyCode keyCode) {
    static NSDictionary<NSNumber *, NSString *> *names;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        names = @{
            @0:@"A", @1:@"S", @2:@"D", @3:@"F", @4:@"H", @5:@"G", @6:@"Z", @7:@"X",
            @8:@"C", @9:@"V", @11:@"B", @12:@"Q", @13:@"W", @14:@"E", @15:@"R",
            @16:@"Y", @17:@"T", @18:@"1", @19:@"2", @20:@"3", @21:@"4", @22:@"6",
            @23:@"5", @24:@"=", @25:@"9", @26:@"7", @27:@"−", @28:@"8", @29:@"0",
            @30:@"]", @31:@"O", @32:@"U", @33:@"[", @34:@"I", @35:@"P", @36:@"↩",
            @37:@"L", @38:@"J", @39:@"'", @40:@"K", @41:@";", @42:@"\\", @43:@",",
            @44:@"/", @45:@"N", @46:@"M", @47:@".", @48:@"⇥", @49:@"Space", @50:@"`",
            @51:@"⌫", @53:@"⎋", @115:@"Home", @116:@"Page Up", @117:@"⌦",
            @119:@"End", @121:@"Page Down", @123:@"←", @124:@"→", @125:@"↓", @126:@"↑",
            @122:@"F1", @120:@"F2", @99:@"F3", @118:@"F4", @96:@"F5", @97:@"F6",
            @98:@"F7", @100:@"F8", @101:@"F9", @109:@"F10", @103:@"F11", @111:@"F12",
        };
    });
    if (keyCode == kVK_Function) return @"Fn / 🌐";
    const JTModifierKey *key = JTModifierForCode(keyCode);
    if (key) {
        NSUInteger index = key - JTModifiers;
        NSString *side = index % 2 ? NSLocalizedStringWithDefaultValue(@"modifier.right", nil, NSBundle.mainBundle, @"Right", nil) : NSLocalizedStringWithDefaultValue(@"modifier.left", nil, NSBundle.mainBundle, @"Left", nil);
        return [NSString stringWithFormat:@"%@ %@", side, (@[@"Control", @"Option", @"Shift", @"Command"])[index/2]];
    }
    return names[@(keyCode)] ?: [NSString stringWithFormat:NSLocalizedString(@"Key %u", nil), keyCode];
}

@interface JTShortcutRecorderField ()
@property(nonatomic, strong) NSNumber *singleCandidate;
@property(nonatomic, strong) NSMutableArray<NSNumber *> *heldModifiers;
- (void)observeModifier:(CGKeyCode)code flags:(CGEventFlags)flags;
@property(nonatomic, assign) CFMachPortRef shortcutEventTap;
@property(nonatomic, assign) CFRunLoopSourceRef shortcutEventTapSource;
- (void)startShortcutEventTap;
- (void)stopShortcutEventTap;
- (void)captureKeyCode:(CGKeyCode)keyCode modifierFlags:(NSUInteger)modifierFlags;
@end

static CGEventRef JTShortcutRecorderEventTapCallback(CGEventTapProxy proxy,
                                                      CGEventType type,
                                                      CGEventRef event,
                                                      void *userInfo) {
    (void)proxy;
    JTShortcutRecorderField *field = (__bridge JTShortcutRecorderField *)userInfo;
    if (type == kCGEventTapDisabledByTimeout || type == kCGEventTapDisabledByUserInput) {
        if (field.shortcutEventTap != NULL) CGEventTapEnable(field.shortcutEventTap, true);
        return event;
    }
    if (!field.window.isKeyWindow || field.window.firstResponder != field) return event;
    if (type == kCGEventFlagsChanged) {
        [field observeModifier:(CGKeyCode)CGEventGetIntegerValueField(event, kCGKeyboardEventKeycode)
                         flags:CGEventGetFlags(event)];
        return event;
    }
    if (type != kCGEventKeyDown) return event;

    CGKeyCode keyCode = (CGKeyCode)CGEventGetIntegerValueField(event,
                                                               kCGKeyboardEventKeycode);
    NSUInteger flags = CGEventGetFlags(event);
    [field captureKeyCode:keyCode modifierFlags:flags];

    // System-reserved combinations such as Control-Down are consumed here so
    // Mission Control/App Expose cannot run before the recorder sees them.
    return NULL;
}

@implementation JTShortcutRecorderField

@synthesize hasRecordedShortcut = _hasRecordedShortcut;

NSString *JTShortcutTitle(NSUInteger modifierFlags, CGKeyCode keyCode, NSArray<NSNumber *> *order) {
    CGEventFlags flags = modifierFlags;
    NSMutableString *value = [NSMutableString string];
    NSArray *symbols = @[@"⌃", @"⌥", @"⇧", @"⌘"];
    for (NSNumber *number in order) {
        if (![number isKindOfClass:NSNumber.class]) continue;
        const JTModifierKey *key = JTModifierForCode(number.unsignedShortValue);
        if (!key || !(modifierFlags & key->family)) continue;
        size_t index = (size_t)(key - JTModifiers);
        NSString *side = index % 2 ? NSLocalizedStringWithDefaultValue(@"modifier.right", nil, NSBundle.mainBundle, @"R", nil) : NSLocalizedStringWithDefaultValue(@"modifier.left", nil, NSBundle.mainBundle, @"L", nil);
        [value appendFormat:@"%@%@ ", side, symbols[index / 2]];
        flags &= ~key->family;
    }
    for (size_t i = 0; i < JT_MODIFIER_COUNT; i += 2) {
        if (flags & JTModifiers[i].family) [value appendString:symbols[i / 2]];
    }
    [value appendString:JTKeyName(keyCode)];
    return value;
}

- (NSString *)shortcutDescription {
    return JTShortcutTitle(self.modifierFlags, self.keyCode, self.modifierKeyOrder);
}

- (void)observeModifier:(CGKeyCode)code flags:(CGEventFlags)flags {
    const JTModifierKey *key = JTModifierForCode(code);
    if (!key && code != kVK_Function) return;
    BOOL down = (flags & (key ? key->side : kCGEventFlagMaskSecondaryFn)) != 0;
    if (down) {
        if ([self.heldModifiers containsObject:@(code)]) return;
        self.singleCandidate = self.heldModifiers.count ? nil : @(code);
        [self.heldModifiers addObject:@(code)];
    } else {
        [self.heldModifiers removeObject:@(code)];
        if ([self.singleCandidate isEqual:@(code)] && !self.heldModifiers.count)
            [self captureKeyCode:code modifierFlags:0];
        self.singleCandidate = nil;
    }
}

- (void)flagsChanged:(NSEvent *)event {
    if (!self.shortcutEventTap) [self observeModifier:event.keyCode flags:(CGEventFlags)event.modifierFlags];
    [super flagsChanged:event];
}

- (void)captureEvent:(NSEvent *)event {
    [self captureKeyCode:event.keyCode
           modifierFlags:event.modifierFlags];
}

- (void)captureKeyCode:(CGKeyCode)keyCode modifierFlags:(NSUInteger)modifierFlags {
    self.singleCandidate = nil;
    NSMutableArray *order = [NSMutableArray array];
    for (NSNumber *code in self.heldModifiers) {
        const JTModifierKey *key = JTModifierForCode(code.unsignedShortValue);
        if (key && (modifierFlags & key->family)) [order addObject:code];
    }
    // Recover side information even if a modifier was held before focusing the field.
    for (size_t i = 0; i < JT_MODIFIER_COUNT; i++) {
        NSNumber *code = @(JTModifiers[i].code);
        if ((modifierFlags & JTModifiers[i].side) && ![order containsObject:code])
            [order addObject:code];
    }
    self.modifierKeyOrder = order;
    self.modifierFlags = JTDeviceIndependentRawCGFlags((CGEventFlags)modifierFlags);
    _keyCode = keyCode;
    _hasRecordedShortcut = YES;
    self.stringValue = self.shortcutDescription;
    if (self.recordingHandler != nil) {
        self.recordingHandler(self);
    }
    if (self.target != nil && self.action != NULL) {
        [NSApp sendAction:self.action to:self.target from:self];
    }
}

- (instancetype)initWithFrame:(NSRect)frameRect {
    self = [super initWithFrame:frameRect];
    if (self) {
        _heldModifiers = [NSMutableArray array];
        _modifierKeyOrder = @[];
        self.editable = NO;
        self.selectable = NO;
        self.bordered = YES;
        self.alignment = NSTextAlignmentCenter;
        self.placeholderString = NSLocalizedString(@"Click, then press a shortcut", nil);
        self.focusRingType = NSFocusRingTypeExterior;
    }
    return self;
}

- (BOOL)acceptsFirstResponder { return YES; }
- (BOOL)becomeFirstResponder {
    BOOL became = [super becomeFirstResponder];
    if (became) {
        self.stringValue = NSLocalizedString(@"Type shortcut…", nil);
        self.singleCandidate = nil;
        [self.heldModifiers removeAllObjects];
        [self startShortcutEventTap];
    }
    return became;
}
- (BOOL)resignFirstResponder {
    BOOL resigned = [super resignFirstResponder];
    if (resigned) {
        [self stopShortcutEventTap];
        self.stringValue = self.hasRecordedShortcut
            ? self.shortcutDescription
            : @"";
    }
    return resigned;
}

- (void)startShortcutEventTap {
    if (self.shortcutEventTap != NULL) return;
    CGEventMask mask = CGEventMaskBit(kCGEventKeyDown) | CGEventMaskBit(kCGEventFlagsChanged);
    CFMachPortRef tap = CGEventTapCreate(kCGSessionEventTap,
                                        kCGHeadInsertEventTap,
                                        kCGEventTapOptionDefault,
                                        mask,
                                        JTShortcutRecorderEventTapCallback,
                                        (__bridge void *)self);
    if (tap == NULL) return;

    CFRunLoopSourceRef source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0);
    if (source == NULL) {
        CFRelease(tap);
        return;
    }
    self.shortcutEventTap = tap;
    self.shortcutEventTapSource = source;
    CFRunLoopAddSource(CFRunLoopGetMain(), source, kCFRunLoopCommonModes);
    CGEventTapEnable(tap, true);
}

- (void)stopShortcutEventTap {
    if (self.shortcutEventTapSource != NULL) {
        CFRunLoopRemoveSource(CFRunLoopGetMain(), self.shortcutEventTapSource,
                              kCFRunLoopCommonModes);
        CFRelease(self.shortcutEventTapSource);
        self.shortcutEventTapSource = NULL;
    }
    if (self.shortcutEventTap != NULL) {
        CFMachPortInvalidate(self.shortcutEventTap);
        CFRelease(self.shortcutEventTap);
        self.shortcutEventTap = NULL;
    }
}

- (void)dealloc {
    [self stopShortcutEventTap];
}

- (void)mouseDown:(NSEvent *)event {
    (void)event;
    [self.window makeFirstResponder:self];
}

- (void)keyDown:(NSEvent *)event {
    [self captureEvent:event];
}

- (BOOL)performKeyEquivalent:(NSEvent *)event {
    // Command shortcuts normally leave a text field through the key-equivalent
    // dispatch path (for example Command-Q or Command-comma). Capture them while
    // this recorder is the first responder instead of invoking the app menu.
    if (self.window.firstResponder == self && event.type == NSEventTypeKeyDown) {
        [self captureEvent:event];
        return YES;
    }
    return [super performKeyEquivalent:event];
}

- (void)setModifierFlags:(NSUInteger)modifierFlags {
    // Preserve historical raw flag values. Some released preference files have
    // extra low bits; display ignores them, but editing another field must not
    // silently normalize them away.
    _modifierFlags = modifierFlags;
    if (_hasRecordedShortcut) {
        self.stringValue = self.shortcutDescription;
    }
}

- (void)setKeyCode:(CGKeyCode)keyCode {
    _keyCode = keyCode;
    if (_hasRecordedShortcut) {
        self.stringValue = self.shortcutDescription;
    }
}

- (void)setModifierFlags:(NSUInteger)modifierFlags keyCode:(CGKeyCode)keyCode {
    _modifierFlags = modifierFlags;
    _keyCode = keyCode;
    _hasRecordedShortcut = YES;
    self.stringValue = self.shortcutDescription;
}

- (void)clearShortcut {
    _modifierFlags = 0;
    _keyCode = 0;
    self.modifierKeyOrder = @[];
    _hasRecordedShortcut = NO;
    self.stringValue = @"";
}

@end
