#import "NosmaiPreviewComponentView.h"

#import <AVFoundation/AVFoundation.h>
#import <NosmaiDetection/NosmaiSDK.h>
#import <NosmaiDetection/NosmaiTypes.h>

#import <react/renderer/components/ModerationReactNativeSpec/ComponentDescriptors.h>
#import <react/renderer/components/ModerationReactNativeSpec/EventEmitters.h>
#import <react/renderer/components/ModerationReactNativeSpec/Props.h>
#import <react/renderer/components/ModerationReactNativeSpec/RCTComponentViewHelpers.h>

using namespace facebook::react;

// Build the same JSON shape the module uses, so the JS mapping is shared.
static NSString *JsonFromResult(NosmaiResult *r) {
  NSMutableArray *detections = [NSMutableArray array];
  for (NosmaiDetectionInfo *d in r.detections) {
    [detections addObject:@{ @"category": @((NSInteger)d.category), @"confidence": @(d.confidence) }];
  }
  NSDictionary *dict = @{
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
  NSData *data = [NSJSONSerialization dataWithJSONObject:dict options:0 error:nil];
  return data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : @"{}";
}

@interface NosmaiPreviewComponentView () <NosmaiListener, AVCaptureVideoDataOutputSampleBufferDelegate>
@end

@implementation NosmaiPreviewComponentView {
  AVCaptureSession *_session;
  AVCaptureVideoPreviewLayer *_previewLayer;
  dispatch_queue_t _videoQueue;
  AVCaptureDevicePosition _position;
  BOOL _running;
}

+ (ComponentDescriptorProvider)componentDescriptorProvider {
  return concreteComponentDescriptorProvider<NosmaiPreviewComponentDescriptor>();
}

- (instancetype)initWithFrame:(CGRect)frame {
  if (self = [super initWithFrame:frame]) {
    static const auto defaultProps = std::make_shared<const NosmaiPreviewProps>();
    _props = defaultProps;
    _position = AVCaptureDevicePositionBack;
    _videoQueue = dispatch_queue_create("nosmai.rn.camera", DISPATCH_QUEUE_SERIAL);
    [self startCamera];
  }
  return self;
}

- (void)updateProps:(Props::Shared const &)props oldProps:(Props::Shared const &)oldProps {
  const auto &newProps = *std::static_pointer_cast<NosmaiPreviewProps const>(props);
  AVCaptureDevicePosition pos =
      newProps.facing == "front" ? AVCaptureDevicePositionFront : AVCaptureDevicePositionBack;
  if (pos != _position) {
    _position = pos;
    [self restartCamera];
  }
  [super updateProps:props oldProps:oldProps];
}

- (void)startCamera {
  if (_running) return;
  AVCaptureSession *session = [AVCaptureSession new];
  session.sessionPreset = AVCaptureSessionPreset1280x720;

  AVCaptureDevice *device = [AVCaptureDevice defaultDeviceWithDeviceType:AVCaptureDeviceTypeBuiltInWideAngleCamera
                                                              mediaType:AVMediaTypeVideo
                                                               position:_position];
  if (device == nil) return;
  NSError *error = nil;
  AVCaptureDeviceInput *input = [AVCaptureDeviceInput deviceInputWithDevice:device error:&error];
  if (input && [session canAddInput:input]) [session addInput:input];

  AVCaptureVideoDataOutput *output = [AVCaptureVideoDataOutput new];
  output.alwaysDiscardsLateVideoFrames = YES;
  output.videoSettings = @{ (id)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA) };
  [output setSampleBufferDelegate:self queue:_videoQueue];
  if ([session canAddOutput:output]) [session addOutput:output];

  _previewLayer = [AVCaptureVideoPreviewLayer layerWithSession:session];
  _previewLayer.videoGravity = AVLayerVideoGravityResizeAspectFill;
  _previewLayer.frame = self.bounds;
  [self.layer addSublayer:_previewLayer];

  [NosmaiSDK startStreamWithListener:self];
  _session = session;
  _running = YES;
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    [session startRunning];
  });
}

- (void)stopCamera {
  if (!_running) return;
  _running = NO;
  [_session stopRunning];
  [NosmaiSDK stopStream];
  [_previewLayer removeFromSuperlayer];
  _previewLayer = nil;
  _session = nil;
}

- (void)restartCamera {
  [self stopCamera];
  [self startCamera];
}

- (void)layoutSubviews {
  [super layoutSubviews];
  _previewLayer.frame = self.bounds;
}

- (void)prepareForRecycle {
  [self stopCamera];
  [super prepareForRecycle];
}

// AVCaptureVideoDataOutputSampleBufferDelegate
- (void)captureOutput:(AVCaptureOutput *)output
    didOutputSampleBuffer:(CMSampleBufferRef)sampleBuffer
           fromConnection:(AVCaptureConnection *)connection {
  CVPixelBufferRef pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer);
  if (pixelBuffer) [NosmaiSDK pushFrame:pixelBuffer rotationDegrees:90];
}

// NosmaiListener (delivers every analyzed frame)
- (void)nosmaiOnResult:(NosmaiResult *)result {
  if (_eventEmitter == nullptr) return;
  std::string json = std::string([JsonFromResult(result) UTF8String]);
  std::static_pointer_cast<const NosmaiPreviewEventEmitter>(_eventEmitter)
      ->onResult(NosmaiPreviewEventEmitter::OnResult{.result = json});
}

@end

// Ensures the component is linked into the app.
Class<RCTComponentViewProtocol> NosmaiPreviewCls(void) {
  return NosmaiPreviewComponentView.class;
}
