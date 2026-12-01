#import "IOKitBridge.h"

#import <CoreFoundation/CoreFoundation.h>
#import <dlfcn.h>
#import <mach/mach.h>

typedef mach_port_t io_object_t;
typedef io_object_t io_service_t;
typedef uint32_t IOOptionBits;

typedef CFMutableDictionaryRef (*IOServiceMatchingFunc)(const char *name);
typedef io_service_t (*IOServiceGetMatchingServiceFunc)(mach_port_t masterPort,
                                                        CFDictionaryRef matching);
typedef kern_return_t (*IORegistryEntryCreateCFPropertyFunc)(io_object_t entry,
                                                             CFStringRef key,
                                                             CFAllocatorRef allocator,
                                                             IOOptionBits options);
typedef kern_return_t (*IOObjectReleaseFunc)(io_object_t object);

static IOServiceMatchingFunc sIOServiceMatching = NULL;
static IOServiceGetMatchingServiceFunc sIOServiceGetMatchingService = NULL;
static IORegistryEntryCreateCFPropertyFunc sIORegistryEntryCreateCFProperty = NULL;
static IOObjectReleaseFunc sIOObjectRelease = NULL;

@interface IOKitBridge (Private)
+ (NSArray<NSString *> *)allBatteryKeys;
@end

static BOOL IOKitLoad(void) {
    static dispatch_once_t onceToken;
    static BOOL loaded = NO;

    dispatch_once(&onceToken, ^{
        // IOKit is present in the dyld shared cache on iOS but is not in the
        // public SDK. Try the framework first, then libSystem, then the
        // global symbol namespace.
        NSArray<NSString *> *paths = @[
            @"/System/Library/Frameworks/IOKit.framework/IOKit",
            @"/usr/lib/libSystem.B.dylib"
        ];

        void *handle = NULL;
        for (NSString *path in paths) {
            handle = dlopen(path.UTF8String, RTLD_NOW | RTLD_LOCAL);
            if (handle) break;
        }
        if (!handle) {
            handle = dlopen(NULL, RTLD_NOW | RTLD_LOCAL);
        }
        if (!handle) return;

        sIOServiceMatching = (IOServiceMatchingFunc)dlsym(handle, "IOServiceMatching");
        sIOServiceGetMatchingService =
            (IOServiceGetMatchingServiceFunc)dlsym(handle, "IOServiceGetMatchingService");
        sIORegistryEntryCreateCFProperty =
            (IORegistryEntryCreateCFPropertyFunc)dlsym(handle, "IORegistryEntryCreateCFProperty");
        sIOObjectRelease = (IOObjectReleaseFunc)dlsym(handle, "IOObjectRelease");

        loaded = sIOServiceMatching &&
                 sIOServiceGetMatchingService &&
                 sIORegistryEntryCreateCFProperty &&
                 sIOObjectRelease;
    });

    return loaded;
}

@implementation IOKitBridge

+ (NSDictionary<NSString *, id> *)powerSourceProperties {
    NSMutableDictionary<NSString *, id> *result = [NSMutableDictionary dictionary];

    if (!IOKitLoad()) return [result copy];

    // kIOMasterPortDefault and kIOMainPortDefault are both defined as 0.
    mach_port_t masterPort = 0;

    CFMutableDictionaryRef matching = sIOServiceMatching("IOPMPowerSource");
    if (!matching) return [result copy];

    io_service_t service = sIOServiceGetMatchingService(masterPort, matching);
    // IOServiceGetMatchingService consumes `matching`; do not CFRelease it here.
    if (service == 0) return [result copy];

    for (NSString *key in [self allBatteryKeys]) {
        CFTypeRef raw = sIORegistryEntryCreateCFProperty(
            service, (__bridge CFStringRef)key, kCFAllocatorDefault, 0
        );
        if (raw) {
            id value = CFBridgingRelease(raw);
            if (value) result[key] = value;
        }
    }

    sIOObjectRelease(service);
    return [result copy];
}

+ (NSArray<NSString *> *)allBatteryKeys {
    // Ordered by usefulness; duplicates across iOS versions are intentional so
    // the Swift layer can probe several candidate names per metric.
    return @[
        @"MaximumCapacityPercent",
        @"MaxCapacityPercent",
        @"BatteryMaximumCapacityPercent",
        @"BatteryHealthPercent",

        @"CycleCount",
        @"BatteryCycleCount",

        @"DesignCapacity",
        @"RawMaxCapacity",
        @"AppleRawMaxCapacity",
        @"NominalChargeCapacity",

        @"MaxCapacity",
        @"CurrentCapacity",
        @"BatteryInstalled",

        @"IsCharging",
        @"BatteryIsCharging",
        @"ExternalConnected",
        @"USBChargerConnected",
        @"WirelessChargerConnected",
        @"MagSafeChargerConnected",
        @"ChargerType",

        @"Temperature",
        @"BatteryTemperature",
        @"Voltage",
        @"Current",
        @"TimeRemaining",
        @"RemainingTime",

        @"BatteryHealth",
        @"BatteryHealthStatus",
        @"BatteryCondition",
        @"BatterySerialNumber",
        @"BatteryFirmwareVersion",
        @"BatteryType",
        @"BatteryChemistry",

        @"PowerSourceState",
        @"IOPowerSources"
    ];
}

+ (id)firstValueForKeys:(NSArray<NSString *> *)keys
            inDictionary:(NSDictionary<NSString *, id> *)dictionary {
    for (NSString *key in keys) {
        id value = dictionary[key];
        if (value) return value;
    }
    return nil;
}

+ (NSString *)describe:(id)value {
    if (!value) return @"—";

    CFTypeRef cf = (__bridge CFTypeRef)value;
    if (CFGetTypeID(cf) == CFBooleanGetTypeID()) {
        return CFBooleanGetValue((CFBooleanRef)cf) ? @"Yes" : @"No";
    }

    if ([value isKindOfClass:[NSString class]]) {
        return (NSString *)value;
    }
    if ([value isKindOfClass:[NSNumber class]]) {
        return [(NSNumber *)value stringValue];
    }
    if ([value isKindOfClass:[NSData class]]) {
        return [(NSData *)value description];
    }
    if ([value isKindOfClass:[NSArray class]] || [value isKindOfClass:[NSDictionary class]]) {
        return [value description];
    }

    return [NSString stringWithFormat:@"%@", value];
}

@end
