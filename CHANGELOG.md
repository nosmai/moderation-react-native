# Changelog

## Unreleased

### Fixed

- Support React Native Fabric builds with `use_frameworks! :linkage => :static`
  by exposing the transitive React timing and codegen framework headers.
- Select only the active iOS device or simulator SDK slice, preventing duplicate
  `NosmaiDetection` module maps during framework builds.
- Exclude unsupported x86_64 simulator builds because the native Nosmai SDK
  simulator archive is arm64-only.

## 2.0.1

### Fixed

- Suspend iOS camera and CoreML/Apple Neural Engine resources when the app
  resigns active, the preview is hidden, or the native view is detached.
- Resume live moderation safely when the app or preview becomes active again.
- Prevent stale asynchronous CameraX startup from reopening the Android camera
  after a preview has stopped.
- Keep camera facing and active state scoped to each native preview view.

### Added

- Add an `active` prop to `NosmaiCameraPreview` for navigation focus control.
- Handle React Native `AppState` changes automatically for live previews.

### Requires

- `NosmaiModerationSDK` 2.0.1 or newer on iOS.
