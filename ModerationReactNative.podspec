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
  # 2.0.1 adds deterministic CoreML/ANE visual suspension used by the preview.
  s.dependency "NosmaiModerationSDK", "~> 2.0.1"
  s.static_framework = true
  s.frameworks = "UIKit", "AVFoundation", "CoreMedia", "CoreVideo"

  # The native SDK ships a static-library xcframework whose headers are not
  # auto-exposed to dependent pods. Select exactly one slice so Clang never sees
  # duplicate NosmaiDetection module maps in framework builds.
  s.pod_target_xcconfig = {
    "NOSMAI_SLICE[sdk=iphoneos*]" => "ios-arm64",
    "NOSMAI_SLICE[sdk=iphonesimulator*]" => "ios-arm64-simulator",
    "HEADER_SEARCH_PATHS" => '"$(PODS_ROOT)/NosmaiModerationSDK/NosmaiDetection.xcframework/$(NOSMAI_SLICE)/Headers"',
    "EXCLUDED_ARCHS[sdk=iphonesimulator*]" => "x86_64",
  }

  # CocoaPods does not auto-propagate a static-library xcframework's link flags to
  # the app target, so force-load the SDK (and ONNX Runtime) into the app here so
  # the module's SDK symbols resolve at link time. On user_target_xcconfig so
  # consumers get it automatically, with no manual linking.
  xcf = '$(PODS_ROOT)/NosmaiModerationSDK/NosmaiDetection.xcframework'
  ort = '$(PODS_ROOT)/NosmaiModerationSDK/onnxruntime'
  s.user_target_xcconfig = {
    "NOSMAI_SLICE[sdk=iphoneos*]" => "ios-arm64",
    "NOSMAI_SLICE[sdk=iphonesimulator*]" => "ios-arm64-simulator",
    "EXCLUDED_ARCHS[sdk=iphonesimulator*]" => "x86_64",
    "OTHER_LDFLAGS" => "-force_load \"#{xcf}/$(NOSMAI_SLICE)/libNosmaiMerged.a\" -force_load \"#{ort}/$(NOSMAI_SLICE)/libonnxruntime.a\"",
  }

  if defined?(install_modules_dependencies) != nil
    install_modules_dependencies(s)
  else
    # Keep standalone CocoaPods tooling able to parse and lint the podspec.
    s.dependency "React-Core"
    s.dependency "React-RCTFabric"
    s.dependency "React-Codegen"
    s.dependency "RCTRequired"
    s.dependency "RCTTypeSafety"
    s.dependency "ReactCommon/turbomodule/core"
  end

  # RN 0.81's exported Fabric and type-safety headers use these pods without
  # declaring every dependency needed by third-party framework targets. Declare
  # them directly so Xcode builds their frameworks before compiling this pod.
  s.dependency "React-timing"
  s.dependency "FBLazyVector"

  # CocoaPods does not expose these transitive framework header roots to
  # third-party Fabric pods. Add them unconditionally: the paths are inert in
  # static-library builds and required for direct use_frameworks! declarations.
  config = s.to_hash["pod_target_xcconfig"] || {}
  headers = config["HEADER_SEARCH_PATHS"] || "$(inherited)"
  framework_headers = [
    '"${PODS_CONFIGURATION_BUILD_DIR}/React-timing/React_timing.framework/Headers"',
    '"${PODS_CONFIGURATION_BUILD_DIR}/FBLazyVector/FBLazyVector.framework/Headers"',
    '"${PODS_CONFIGURATION_BUILD_DIR}/RCTRequired/RCTRequired.framework/Headers"',
    '"${PODS_CONFIGURATION_BUILD_DIR}/RCTTypeSafety/RCTTypeSafety.framework/Headers"',
  ]
  config["HEADER_SEARCH_PATHS"] = ([headers] + framework_headers).join(" ")
  s.pod_target_xcconfig = config
end
