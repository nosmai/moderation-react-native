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
  NSDictionary *dict = @{
    @"isUnsafe": @(r.isUnsafe),
    @"nsfw": @((NSInteger)r.nsfw),
    @"nsfwSafe": @(r.nsfwSafe),
    @"nsfwSexy": @(r.nsfwSexy),
    @"nsfwExplicit": @(r.nsfwExplicit),
  };
  NSData *data = [NSJSONSerialization dataWithJSONObject:dict options:0 error:nil];
  return data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : @"{}";
}

@interface NosmaiPreviewComponentView () <NosmaiListener, AVCaptureVideoDataOutputSampleBufferDelegate>
@end

@implementation NosmaiPreviewComponentView {
  AVCaptureSession *_session;
  AVCaptureVideoDataOutput *_videoOutput;
  AVCaptureVideoPreviewLayer *_previewLayer;
  dispatch_queue_t _sessionQueue;
  dispatch_queue_t _videoQueue;
  AVCaptureDevicePosition _position;
  BOOL _running;
  BOOL _active;
  BOOL _attached;
  BOOL _permissionRequestInFlight;
  id _willResignObserver;
  id _didBecomeActiveObserver;
}

+ (ComponentDescriptorProvider)componentDescriptorProvider {
  return concreteComponentDescriptorProvider<NosmaiPreviewComponentDescriptor>();
}

- (instancetype)initWithFrame:(CGRect)frame {
  if (self = [super initWithFrame:frame]) {
    static const auto defaultProps = std::make_shared<const NosmaiPreviewProps>();
    _props = defaultProps;
    _position = AVCaptureDevicePositionBack;
    _active = YES;
    _sessionQueue = dispatch_queue_create("nosmai.rn.camera.session", DISPATCH_QUEUE_SERIAL);
    _videoQueue = dispatch_queue_create("nosmai.rn.camera", DISPATCH_QUEUE_SERIAL);

    __weak NosmaiPreviewComponentView *weakSelf = self;
    _willResignObserver =
        [NSNotificationCenter.defaultCenter
            addObserverForName:UIApplicationWillResignActiveNotification
                        object:nil
                         queue:NSOperationQueue.mainQueue
                    usingBlock:^(__unused NSNotification *note) {
                      [weakSelf suspendCamera];
                    }];
    _didBecomeActiveObserver =
        [NSNotificationCenter.defaultCenter
            addObserverForName:UIApplicationDidBecomeActiveNotification
                        object:nil
                         queue:NSOperationQueue.mainQueue
                    usingBlock:^(__unused NSNotification *note) {
                      [weakSelf resumeCamera];
                    }];
  }
  return self;
}

- (void)updateProps:(Props::Shared const &)props oldProps:(Props::Shared const &)oldProps {
  const auto &newProps = *std::static_pointer_cast<NosmaiPreviewProps const>(props);
  AVCaptureDevicePosition pos =
      newProps.facing == "front" ? AVCaptureDevicePositionFront : AVCaptureDevicePositionBack;
  const BOOL facingChanged = pos != _position;
  const BOOL activeChanged = newProps.active != _active;
  _position = pos;
  _active = newProps.active;

  if (facingChanged) {
    [self restartCamera];
  } else if (activeChanged) {
    if (_active) [self resumeCamera];
    else [self suspendCamera];
  }
  [super updateProps:props oldProps:oldProps];
}

- (void)configureCamera {
  if (_session != nil) return;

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

  _videoOutput = output;
  _session = session;
}

- (void)resumeCamera {
  if (_running || !_active || !_attached ||
      UIApplication.sharedApplication.applicationState != UIApplicationStateActive) {
    return;
  }

  AVAuthorizationStatus status =
      [AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo];
  if (status == AVAuthorizationStatusNotDetermined) {
    if (_permissionRequestInFlight) return;
    _permissionRequestInFlight = YES;
    __weak NosmaiPreviewComponentView *weakSelf = self;
    [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo
                            completionHandler:^(__unused BOOL granted) {
      dispatch_async(dispatch_get_main_queue(), ^{
        NosmaiPreviewComponentView *strongSelf = weakSelf;
        if (strongSelf == nil) return;
        strongSelf->_permissionRequestInFlight = NO;
        [strongSelf resumeCamera];
      });
    }];
    return;
  }
  if (status != AVAuthorizationStatusAuthorized) return;

  [self configureCamera];
  if (_session == nil) return;

  [NosmaiSDK startStreamWithListener:self];
  _running = YES;
  AVCaptureSession *session = _session;
  dispatch_async(_sessionQueue, ^{
    if (!session.isRunning) [session startRunning];
  });
}

- (void)suspendCamera {
  if (!_running) return;
  _running = NO;
  [NosmaiSDK suspendVisualModeration];
  AVCaptureSession *session = _session;
  dispatch_async(_sessionQueue, ^{
    if (session.isRunning) [session stopRunning];
  });
}

- (void)stopCamera {
  [self suspendCamera];
  [_videoOutput setSampleBufferDelegate:nil queue:NULL];
  _videoOutput = nil;
  [_previewLayer removeFromSuperlayer];
  _previewLayer = nil;
  _session = nil;
}

- (void)restartCamera {
  [self stopCamera];
  [self resumeCamera];
}

- (void)didMoveToWindow {
  [super didMoveToWindow];
  _attached = self.window != nil;
  if (_attached) [self resumeCamera];
  else [self stopCamera];
}

- (void)layoutSubviews {
  [super layoutSubviews];
  _previewLayer.frame = self.bounds;
}

- (void)prepareForRecycle {
  _active = NO;
  _attached = NO;
  [self stopCamera];
  [super prepareForRecycle];
}

- (void)dealloc {
  [_videoOutput setSampleBufferDelegate:nil queue:NULL];
  if (_willResignObserver != nil) {
    [NSNotificationCenter.defaultCenter removeObserver:_willResignObserver];
  }
  if (_didBecomeActiveObserver != nil) {
    [NSNotificationCenter.defaultCenter removeObserver:_didBecomeActiveObserver];
  }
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
