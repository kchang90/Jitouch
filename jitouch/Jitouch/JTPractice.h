#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN
// The settings window owns one foreground practice session at a time.
void JTPracticeOpen(NSString *application);
void JTPracticeClose(void);
void JTPracticeContext(NSString *application);
BOOL JTPracticeActive(void);
NSString *JTPracticeApplication(void);
void JTPracticeKey(NSDictionary *command, BOOL down);
void JTPracticeRelease(void);
void JTPracticeAngle(NSNumber * _Nullable degrees);
double JTPracticeSlope(double original, BOOL leftHanded);

typedef struct { int count; double edge, gap, delay; BOOL builtin; } JTPosture;
void JTContactFrame(int device, BOOL builtin, const float *x, const float *y,
                    int count, double time);
JTPosture JTCurrentPosture(void);
NSDictionary *JTPostureInfo(JTPosture s);
BOOL JTPostureBlocked(NSDictionary *command, JTPosture posture, NSString *gesture);
void JTPracticeReport(NSString *gesture, int device, NSString *phase, double amount);
NSDictionary *JTBindingIdentity(NSDictionary *binding);
void JTRecordGesture(NSDictionary *command, NSString *gesture, int device, NSString * _Nullable application, JTPosture posture, BOOL blocked);
NSArray<NSDictionary<NSString *,id> *> *JTRecentGestures(void);
unsigned JTPracticeGeneration(void);
NS_ASSUME_NONNULL_END
