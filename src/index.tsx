// @nosmai/moderation-react-native
// On-device content and text moderation for React Native, wrapping the native
// Nosmai SDK (CoreML/ANE on iOS, NCNN/Vulkan on Android).

import Native from './NativeModerationReactNative';
import { toResult, toTextResult, toVideoResult } from './mapping';
import type {
  NosmaiCategory,
  NosmaiInitResult,
  NosmaiModel,
  NosmaiNsfwClass,
  NosmaiResult,
  NosmaiTextResult,
  NosmaiVideoResult,
} from './types';

export * from './types';
export * from './live';

export const NosmaiModeration = {
  /**
   * Validate the license and load only the requested models. Call once at
   * startup. On failure, result.success is false and result.error explains why.
   */
  async initialize(licenseKey: string, models: NosmaiModel[] = []): Promise<NosmaiInitResult> {
    const d = JSON.parse(await Native.initialize(licenseKey, models));
    return { success: !!d?.success, error: d?.error ? String(d.error) : undefined };
  },

  /** Load the chat text-moderation model. Call after initialize(). */
  initializeText(): Promise<boolean> {
    return Native.initializeText();
  },

  /** Moderate a single image file (objects + NSFW). */
  async analyzeImage(filePath: string): Promise<NosmaiResult> {
    return toResult(JSON.parse(await Native.analyzeImage(filePath)));
  },

  /** Moderate a recorded video, sampling one frame every frameIntervalMs. */
  async analyzeVideo(filePath: string, frameIntervalMs = 500): Promise<NosmaiVideoResult> {
    return toVideoResult(JSON.parse(await Native.analyzeVideo(filePath, frameIntervalMs)));
  },

  /** Moderate a chat message (blocklist then classifier). */
  async moderateText(message: string): Promise<NosmaiTextResult> {
    return toTextResult(JSON.parse(await Native.moderateText(message)));
  },

  /** Override an object-class confidence threshold (0..1). */
  setThreshold(category: NosmaiCategory, value: number): void {
    Native.setThreshold(category, value);
  },

  /** Override an NSFW threshold (explicit = BLOCK bar, sexy = WARN bar). */
  setNsfwThreshold(nsfwClass: NosmaiNsfwClass, value: number): void {
    Native.setNsfwThreshold(nsfwClass, value);
  },

  /** Release the engine and free memory. */
  shutdown(): void {
    Native.shutdown();
  },
};
