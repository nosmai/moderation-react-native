// Public types for @nosmai/moderation-react-native. String enums mirror the
// native SDK (and the web SDK) so the API feels the same across platforms.

export type NosmaiModel = 'nsfw' | 'text';

export type NosmaiNsfwVerdict = 'safe' | 'warn' | 'block';

// The threshold target for setNsfwThreshold: explicit = BLOCK bar, sexy = WARN bar.
export type NosmaiNsfwClass = 'explicit' | 'sexy';

export type NosmaiTextCategory =
  | 'safe'
  | 'profanity'
  | 'toxic'
  | 'hate'
  | 'harassment'
  | 'threat';

export type NosmaiTextLayer = 'none' | 'blocklist' | 'classifier';

export interface NosmaiNsfwScores {
  safe: number;
  sexy: number;
  explicit: number;
}

export interface NosmaiResult {
  isUnsafe: boolean; // true when nsfw is 'block'
  nsfw: NosmaiNsfwVerdict;
  nsfwScores: NosmaiNsfwScores;
}

export interface NosmaiTextResult {
  blocked: boolean;
  layer: NosmaiTextLayer;
  category: NosmaiTextCategory;
  score: number; // 1.0 for a blocklist hit, model probability otherwise
  matchedWord?: string; // set only on a blocklist hit
}

export interface NosmaiVideoResult {
  isUnsafe: boolean;
  framesAnalyzed: number;
  nsfw: NosmaiNsfwVerdict;
  nsfwFlaggedMs: number[];
}

export interface NosmaiInitResult {
  success: boolean;
  error?: string; // set when success is false (invalid / expired / network)
}
