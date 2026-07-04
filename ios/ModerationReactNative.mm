#import "ModerationReactNative.h"

#import <UIKit/UIKit.h>
#import <NosmaiDetection/NosmaiSDK.h>
#import <NosmaiDetection/NosmaiTypes.h>

@implementation ModerationReactNative

// ---- enum mapping (JS string -> native enum) ----

static NosmaiModelOptions ModelsFromArray(NSArray *models) {
  NosmaiModelOptions mask = 0;
  for (id m in models) {
    NSString *s = [m description];
    if ([s isEqualToString:@"objectDetection"]) mask |= NosmaiModelOptionsObjectDetection;
    else if ([s isEqualToString:@"nsfw"]) mask |= NosmaiModelOptionsNsfw;
    else if ([s isEqualToString:@"text"]) mask |= NosmaiModelOptionsText;
  }
  return mask;
}

static NosmaiCategory CategoryFromString(NSString *c) {
  if ([c isEqualToString:@"drug"]) return NosmaiCategoryDrug;
  if ([c isEqualToString:@"cigarette"]) return NosmaiCategoryCigarette;
  if ([c isEqualToString:@"alcohol"]) return NosmaiCategoryAlcohol;
  return NosmaiCategoryWeapon;
}

static NosmaiNsfwClass NsfwClassFromString(NSString *c) {
  if ([c isEqualToString:@"sexy"]) return NosmaiNsfwClassSexy;
  return NosmaiNsfwClassExplicit;
}

// ---- native result -> plain dictionary (enums as ordinals) ----

static NSDictionary *DictFromResult(NosmaiResult *r) {
  NSMutableArray *detections = [NSMutableArray array];
  for (NosmaiDetectionInfo *d in r.detections) {
    [detections addObject:@{ @"category": @((NSInteger)d.category), @"confidence": @(d.confidence) }];
  }
  return @{
    @"isUnsafe": @(r.isUnsafe),
    @"detections": detections,
    @"nsfw": @((NSInteger)r.nsfw),
    @"nsfwSafe": @(r.nsfwSafe),
    @"nsfwSexy": @(r.nsfwSexy),
    @"nsfwExplicit": @(r.nsfwExplicit),
    @"rawWeapon": @(r.rawWeapon),
    @"rawDrug": @(r.rawDrug),
    @"rawCigarette": @(r.rawCigarette),
    @"rawAlcohol": @(r.rawAlcohol),
  };
}

static NSDictionary *DictFromTextResult(NosmaiTextResult *r) {
  return @{
    @"blocked": @(r.blocked),
    @"layer": @((NSInteger)r.layer),
    @"category": @((NSInteger)r.category),
    @"score": @(r.score),
    @"matchedWord": r.matchedWord ?: @"",
  };
}

static NSDictionary *DictFromVideoResult(NosmaiVideoResult *r) {
  NSMutableArray *categories = [NSMutableArray array];
  for (NSNumber *c in r.categories) [categories addObject:c];
  NSMutableArray *flags = [NSMutableArray array];
  for (NosmaiVideoFlag *f in r.flags) {
    [flags addObject:@{
      @"timestampMs": @(f.timestampMs),
      @"category": @((NSInteger)f.category),
      @"confidence": @(f.confidence),
    }];
  }
  NSMutableArray *nsfwFlagged = [NSMutableArray array];
  for (NSNumber *t in r.nsfwFlaggedTimestampsMs) [nsfwFlagged addObject:t];
  return @{
    @"isUnsafe": @(r.isUnsafe),
    @"framesAnalyzed": @(r.framesAnalyzed),
    @"nsfw": @((NSInteger)r.nsfw),
    @"categories": categories,
    @"flags": flags,
    @"nsfwFlaggedMs": nsfwFlagged,
  };
}

static NSString *ToJson(id obj) {
  NSError *err = nil;
  NSData *data = [NSJSONSerialization dataWithJSONObject:obj options:0 error:&err];
  if (data == nil) return @"{}";
  return [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
}

// ---- TurboModule methods ----

- (void)initialize:(NSString *)licenseKey
            models:(NSArray *)models
           resolve:(RCTPromiseResolveBlock)resolve
            reject:(RCTPromiseRejectBlock)reject {
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    NSError *error = nil;
    BOOL ok = [NosmaiSDK initializeWithLicenseKey:licenseKey
                                           models:ModelsFromArray(models)
                                            error:&error];
    resolve(ToJson(@{ @"success": @(ok), @"error": ok ? [NSNull null] : (error.localizedDescription ?: @"initialization failed") }));
  });
}

- (void)initializeText:(RCTPromiseResolveBlock)resolve
                reject:(RCTPromiseRejectBlock)reject {
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    resolve(@([NosmaiSDK initializeTextWithError:nil]));
  });
}

- (void)analyzeImage:(NSString *)filePath
             resolve:(RCTPromiseResolveBlock)resolve
              reject:(RCTPromiseRejectBlock)reject {
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    UIImage *image = [UIImage imageWithContentsOfFile:filePath];
    if (image == nil) { reject(@"image_error", @"Could not read image at path", nil); return; }
    NosmaiResult *r = [NosmaiSDK analyzeImage:image];
    if (r == nil) { reject(@"analyze_error", @"Image analysis failed", nil); return; }
    resolve(ToJson(DictFromResult(r)));
  });
}

- (void)analyzeVideo:(NSString *)filePath
     frameIntervalMs:(double)frameIntervalMs
             resolve:(RCTPromiseResolveBlock)resolve
              reject:(RCTPromiseRejectBlock)reject {
  NSURL *url = [NSURL fileURLWithPath:filePath];
  [NosmaiSDK analyzeVideoURL:url
             frameIntervalMs:(int64_t)frameIntervalMs
                    progress:nil
                  completion:^(NosmaiVideoResult *r) {
    resolve(ToJson(DictFromVideoResult(r)));
  }];
}

- (void)moderateText:(NSString *)message
             resolve:(RCTPromiseResolveBlock)resolve
              reject:(RCTPromiseRejectBlock)reject {
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    NosmaiTextResult *r = [NosmaiSDK moderateText:message];
    if (r == nil) { reject(@"text_error", @"Text moderation failed (not initialized?)", nil); return; }
    resolve(ToJson(DictFromTextResult(r)));
  });
}

- (void)setThreshold:(NSString *)category value:(double)value {
  [NosmaiSDK setThreshold:CategoryFromString(category) value:(float)value];
}

- (void)setNsfwThreshold:(NSString *)nsfwClass value:(double)value {
  [NosmaiSDK setNsfwThreshold:NsfwClassFromString(nsfwClass) value:(float)value];
}

- (void)shutdown {
  [NosmaiSDK shutdown];
}

- (std::shared_ptr<facebook::react::TurboModule>)getTurboModule:
    (const facebook::react::ObjCTurboModule::InitParams &)params {
  return std::make_shared<facebook::react::NativeModerationReactNativeSpecJSI>(params);
}

+ (NSString *)moduleName {
  return @"ModerationReactNative";
}

@end
