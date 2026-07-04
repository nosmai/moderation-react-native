import { TurboModuleRegistry, type TurboModule } from 'react-native';

// Low-level TurboModule interface (codegen). Complex results cross the bridge as
// JSON strings (robust across codegen versions); the typed facade in index.tsx
// parses them into string-enum result types. Do not use this directly - use
// NosmaiModeration.
export interface Spec extends TurboModule {
  // Validate the license and load the requested models. `models` are the string
  // names: "objectDetection" | "nsfw" | "text". Returns JSON { success, error }.
  initialize(licenseKey: string, models: string[]): Promise<string>;

  // Load the text model (after initialize). Resolves true on success.
  initializeText(): Promise<boolean>;

  // Moderate one image file. Returns a JSON result.
  analyzeImage(filePath: string): Promise<string>;

  // Moderate a recorded video, sampling one frame every frameIntervalMs.
  analyzeVideo(filePath: string, frameIntervalMs: number): Promise<string>;

  // Moderate a chat message. Returns a JSON result.
  moderateText(message: string): Promise<string>;

  // Override an object-class threshold. category: weapon|drug|cigarette|alcohol.
  setThreshold(category: string, value: number): void;

  // Override an NSFW threshold. nsfwClass: explicit|sexy.
  setNsfwThreshold(nsfwClass: string, value: number): void;

  // Release the engine and free memory.
  shutdown(): void;
}

export default TurboModuleRegistry.getEnforcing<Spec>('ModerationReactNative');
