#import <Foundation/Foundation.h>
NS_ASSUME_NONNULL_BEGIN
/// The only gateway to macOS 27's private MenuBarClientCore framework.
BOOL MBVAvailable(void);
/// Shows only the given system items and apps. Lasts until the returned assertion is
/// invalidated or this process exits. The completion runs on the main queue.
void MBVActivate(NSArray<NSNumber *> *systemItems, NSArray<NSString *> *bundleIDs,
                 void (^completion)(id _Nullable assertion, NSString *_Nullable error));
void MBVInvalidate(id assertion);
NS_ASSUME_NONNULL_END
