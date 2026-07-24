# Changelog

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
