import type { ViewProps } from 'react-native';
import type {
  DirectEventHandler,
  WithDefault,
} from 'react-native/Libraries/Types/CodegenTypes';
import codegenNativeComponent from 'react-native/Libraries/Utilities/codegenNativeComponent';

// Native camera-preview view (Fabric). It owns the camera session, feeds frames
// to the SDK, and emits a per-frame moderation result (JSON) via onResult.
type ResultEvent = Readonly<{ result: string }>;

interface NativeProps extends ViewProps {
  facing?: string; // "front" | "back"
  active?: WithDefault<boolean, true>;
  onResult?: DirectEventHandler<ResultEvent>;
}

export default codegenNativeComponent<NativeProps>('NosmaiPreview');
