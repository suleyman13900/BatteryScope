#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Thin, sideload-friendly bridge to the private IOKit `IOPMPowerSource` service.
/// No private entitlements are requested; symbols are resolved at runtime.
@interface IOKitBridge : NSObject

/// Raw property dictionary. Returns an empty dictionary if IOKit is unavailable.
+ (NSDictionary<NSString *, id> *)powerSourceProperties;

/// First non-nil value for the given ordered key candidates.
+ (nullable id)firstValueForKeys:(NSArray<NSString *> *)keys
                    inDictionary:(NSDictionary<NSString *, id> *)dictionary;

/// Stable human-readable representation used in the raw dump and exports.
+ (NSString *)describe:(id)value;

@end

NS_ASSUME_NONNULL_END
