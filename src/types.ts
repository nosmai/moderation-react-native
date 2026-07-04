// Public types for @nosmai/moderation-react-native. String enums mirror the
// native SDK (and the web SDK) so the API feels the same across platforms.

export type NosmaiModel = 'objectDetection' | 'nsfw' | 'text';

export type NosmaiCategory = 'weapon' | 'drug' | 'cigarette' | 'alcohol';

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

export interface NosmaiObjectDetection {
  category: NosmaiCategory;
  confidence: number;
}

export interface NosmaiNsfwScores {
  safe: number;
  sexy: number;
  explicit: number;
}

export interface NosmaiRawScores {
  weapon: number;
  drug: number;
  cigarette: number;
  alcohol: number;
}

export interface NosmaiResult {
  isUnsafe: boolean; // any object flagged OR nsfw is 'block'
  detections: NosmaiObjectDetection[];
  nsfw: NosmaiNsfwVerdict;
  nsfwScores: NosmaiNsfwScores;
  rawScores: NosmaiRawScores; // best score per class, for tuning
}

export interface NosmaiTextResult {
  blocked: boolean;
  layer: NosmaiTextLayer;
  category: NosmaiTextCategory;
  score: number; // 1.0 for a blocklist hit, model probability otherwise
  matchedWord?: string; // set only on a blocklist hit
}

export interface NosmaiVideoFlag {
  timestampMs: number;
  category: NosmaiCategory;
  confidence: number;
}

export interface NosmaiVideoResult {
  isUnsafe: boolean;
  categories: NosmaiCategory[];
  flags: NosmaiVideoFlag[];
  framesAnalyzed: number;
  nsfw: NosmaiNsfwVerdict;
  nsfwFlaggedMs: number[];
}

export interface NosmaiInitResult {
  success: boolean;
  error?: string; // set when success is false (invalid / expired / network)
}
