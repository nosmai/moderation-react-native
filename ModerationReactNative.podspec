require "json"

package = JSON.parse(File.read(File.join(__dir__, "package.json")))

Pod::Spec.new do |s|
  s.name         = "ModerationReactNative"
  s.version      = package["version"]
  s.summary      = package["description"]
  s.homepage     = package["homepage"]
  s.license      = package["license"]
  s.authors      = package["author"]

  # iOS 15.1: the native SDK's ONNX Runtime static lib is built minos 15.1.
  s.platform     = :ios, "15.1"
  s.source       = { :git => "https://github.com/nosmai/moderation-react-native.git", :tag => "#{s.version}" }

  s.source_files = "ios/**/*.{h,m,mm,swift,cpp}"
  s.private_header_files = "ios/**/*.h"

  # The native moderation SDK (CocoaPods). It ships a static-library xcframework,
  # so this pod (and the host app) must be static.
  s.dependency "NosmaiModerationSDK", "~> 1.0.1"
  s.static_framework = true
  s.frameworks = "UIKit", "AVFoundation", "CoreMedia", "CoreVideo"

  # The native SDK ships a static-library xcframework whose headers are not
  # auto-exposed to dependent pods, so point this module's compile at them.
  s.pod_target_xcconfig = {
    "HEADER_SEARCH_PATHS" => '"$(PODS_ROOT)/NosmaiModerationSDK/NosmaiDetection.xcframework/ios-arm64/Headers" "$(PODS_ROOT)/NosmaiModerationSDK/NosmaiDetection.xcframework/ios-arm64-simulator/Headers"',
    "EXCLUDED_ARCHS[sdk=iphonesimulator*]" => "x86_64",
  }

  install_modules_dependencies(s)
end
