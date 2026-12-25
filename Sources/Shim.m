#import "Shim.h"
#import <dlfcn.h>
#import <objc/message.h>

static Class cfgClass, assertClass;

BOOL MBVAvailable(void) {
    static BOOL ok; static dispatch_once_t once;
    dispatch_once(&once, ^{
        dlopen("/System/Library/PrivateFrameworks/MenuBarClientCore.framework/MenuBarClientCore", RTLD_NOW | RTLD_LOCAL);
        cfgClass = NSClassFromString(@"MBAssessmentModeConfiguration");
        assertClass = NSClassFromString(@"MBAssessmentModeAssertion");
        ok = [cfgClass instancesRespondToSelector:NSSelectorFromString(@"initWithAllowedSystemItems:allowedBundleIdentifiers:")]
          && [assertClass instancesRespondToSelector:NSSelectorFromString(@"activateWithConfiguration:completionHandler:")]
          && [assertClass instancesRespondToSelector:NSSelectorFromString(@"invalidate")];
    });
    return ok;
}

void MBVActivate(NSArray<NSNumber *> *systemItems, NSArray<NSString *> *bundleIDs,
                 void (^completion)(id, NSString *)) {
    void (^finish)(id, NSString *) = ^(id a, NSString *e) {
        dispatch_async(dispatch_get_main_queue(), ^{ completion(a, e); });
    };
    if (!MBVAvailable()) { finish(nil, @"Hiding is not available on this version of macOS"); return; }
    @try {
        id cfg = ((id (*)(id, SEL, id, id))objc_msgSend)([cfgClass alloc],
            NSSelectorFromString(@"initWithAllowedSystemItems:allowedBundleIdentifiers:"), systemItems, bundleIDs);
        id assertion = [[assertClass alloc] init];
        if (!cfg || !assertion) { finish(nil, @"Could not create the configuration"); return; }
        ((void (*)(id, SEL, id, void (^)(NSError *)))objc_msgSend)(assertion,
            NSSelectorFromString(@"activateWithConfiguration:completionHandler:"), cfg, ^(NSError *error) {
                finish(error ? nil : assertion, error.localizedDescription);
            });
    } @catch (NSException *x) { finish(nil, x.reason ?: x.name); }
}

void MBVInvalidate(id assertion) {
    @try { ((void (*)(id, SEL))objc_msgSend)(assertion, NSSelectorFromString(@"invalidate")); }
    @catch (NSException *x) { NSLog(@"Tuckbar: invalidate: %@", x.reason); }
}
