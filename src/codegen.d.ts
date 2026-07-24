// Type shims for the React Native codegen deep imports. RN 0.85's strict-API
// package exports block TypeScript from resolving these paths, but codegen (which
// parses the source at build time) still needs the real imports. These ambient
// declarations satisfy the type checker without changing the imports codegen sees.

declare module 'react-native/Libraries/Types/CodegenTypes' {
  export type DirectEventHandler<T> = (event: { nativeEvent: T }) => void;
  export type BubblingEventHandler<T> = (event: { nativeEvent: T }) => void;
  export type Double = number;
  export type Float = number;
  export type Int32 = number;
  export type UnsafeObject = object;
  export type WithDefault<T, Default> = T | Default | null | undefined;
}

declare module 'react-native/Libraries/Utilities/codegenNativeComponent' {
  import type { HostComponent } from 'react-native';
  export default function codegenNativeComponent<Props>(
    name: string
  ): HostComponent<Props>;
}
