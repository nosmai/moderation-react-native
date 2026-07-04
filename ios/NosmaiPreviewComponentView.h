#import <React/RCTViewComponentView.h>

NS_ASSUME_NONNULL_BEGIN

// Fabric camera-preview component. Owns an AVCaptureSession, feeds frames to the
// Nosmai SDK, and emits a per-frame result via the onResult event.
@interface NosmaiPreviewComponentView : RCTViewComponentView
@end

NS_ASSUME_NONNULL_END
