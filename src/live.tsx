// Live camera moderation. Render <NosmaiCameraPreview /> to open the camera and
// stream per-frame results. The native view owns the camera lifecycle: mount to
// start, unmount to stop.

import { useEffect, useState } from 'react';
import { AppState, type ViewProps } from 'react-native';
import NosmaiPreview from './NosmaiPreviewNativeComponent';
import { toResult } from './mapping';
import type { NosmaiResult } from './types';

export type NosmaiCameraFacing = 'front' | 'back';

export interface NosmaiCameraPreviewProps extends ViewProps {
  facing?: NosmaiCameraFacing;
  // Set false while a navigation screen is hidden. App backgrounding is handled
  // automatically even when this remains true.
  active?: boolean;
  // Called for each analyzed frame with the moderation verdict.
  onResult?: (result: NosmaiResult) => void;
}

// Camera preview + live moderation. Give it a style/size and mount it.
export function NosmaiCameraPreview({
  facing = 'back',
  active = true,
  onResult,
  ...props
}: NosmaiCameraPreviewProps) {
  const [appActive, setAppActive] = useState(
    AppState.currentState == null || AppState.currentState === 'active'
  );

  useEffect(() => {
    const subscription = AppState.addEventListener('change', (state) => {
      setAppActive(state === 'active');
    });
    return () => subscription.remove();
  }, []);

  return (
    <NosmaiPreview
      facing={facing}
      active={active && appActive}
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
