// Maps the native wire format (plain objects with enum ordinals) into the typed,
// string-enum result shapes. Shared by the request API and the live stream.

import type {
  NosmaiNsfwVerdict,
  NosmaiResult,
  NosmaiTextCategory,
  NosmaiTextLayer,
  NosmaiTextResult,
  NosmaiVideoResult,
} from './types';

const NSFW_VERDICT: NosmaiNsfwVerdict[] = ['safe', 'warn', 'block'];
const TEXT_CATEGORY: NosmaiTextCategory[] = [
  'safe',
  'profanity',
  'toxic',
  'hate',
  'harassment',
  'threat',
];
const TEXT_LAYER: NosmaiTextLayer[] = ['none', 'blocklist', 'classifier'];

const num = (v: unknown): number => (typeof v === 'number' ? v : 0);

export function toResult(d: any): NosmaiResult {
  return {
    isUnsafe: !!d?.isUnsafe,
    nsfw: NSFW_VERDICT[num(d?.nsfw)] ?? 'safe',
    nsfwScores: {
      safe: num(d?.nsfwSafe),
      sexy: num(d?.nsfwSexy),
      explicit: num(d?.nsfwExplicit),
    },
  };
}

export function toTextResult(d: any): NosmaiTextResult {
  return {
    blocked: !!d?.blocked,
    layer: TEXT_LAYER[num(d?.layer)] ?? 'none',
    category: TEXT_CATEGORY[num(d?.category)] ?? 'safe',
    score: num(d?.score),
    matchedWord: d?.matchedWord ? String(d.matchedWord) : undefined,
  };
}

export function toVideoResult(d: any): NosmaiVideoResult {
  return {
    isUnsafe: !!d?.isUnsafe,
    framesAnalyzed: num(d?.framesAnalyzed),
    nsfw: NSFW_VERDICT[num(d?.nsfw)] ?? 'safe',
    nsfwFlaggedMs: Array.isArray(d?.nsfwFlaggedMs)
      ? d.nsfwFlaggedMs.map(num)
      : [],
  };
}
