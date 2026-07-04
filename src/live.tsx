// Live camera moderation. Render <NosmaiCameraPreview /> to open the camera and
// stream per-frame results. The native view owns the camera lifecycle: mount to
// start, unmount to stop.

import type { ViewProps } from 'react-native';
import NosmaiPreview from './NosmaiPreviewNativeComponent';
import { toResult } from './mapping';
import type { NosmaiResult } from './types';

export type NosmaiCameraFacing = 'front' | 'back';

export interface NosmaiCameraPreviewProps extends ViewProps {
  facing?: NosmaiCameraFacing;
  // Called for each analyzed frame with the moderation verdict.
  onResult?: (result: NosmaiResult) => void;
}

// Camera preview + live moderation. Give it a style/size and mount it.
export function NosmaiCameraPreview({
  facing = 'back',
  onResult,
  ...props
}: NosmaiCameraPreviewProps) {
  return (
    <NosmaiPreview
      facing={facing}
      onResult={(e: { nativeEvent: { result: string } }) => {
        if (!onResult) return;
        try {
          onResult(toResult(JSON.parse(e.nativeEvent.result)));
        } catch {
          /* ignore malformed frame */
        }
      }}
      {...props}
    />
  );
}
