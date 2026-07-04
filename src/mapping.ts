// Maps the native wire format (plain objects with enum ordinals) into the typed,
// string-enum result shapes. Shared by the request API and the live stream.

import type {
  NosmaiCategory,
  NosmaiNsfwVerdict,
  NosmaiObjectDetection,
  NosmaiResult,
  NosmaiTextCategory,
  NosmaiTextLayer,
  NosmaiTextResult,
  NosmaiVideoFlag,
  NosmaiVideoResult,
} from './types';

const CATEGORY: NosmaiCategory[] = ['weapon', 'drug', 'cigarette', 'alcohol'];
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
const cat = (v: unknown): NosmaiCategory => CATEGORY[num(v)] ?? 'weapon';

export function toResult(d: any): NosmaiResult {
  const detections: NosmaiObjectDetection[] = Array.isArray(d?.detections)
    ? d.detections.map((x: any) => ({ category: cat(x?.category), confidence: num(x?.confidence) }))
    : [];
  return {
    isUnsafe: !!d?.isUnsafe,
    detections,
    nsfw: NSFW_VERDICT[num(d?.nsfw)] ?? 'safe',
    nsfwScores: { safe: num(d?.nsfwSafe), sexy: num(d?.nsfwSexy), explicit: num(d?.nsfwExplicit) },
    rawScores: {
      weapon: num(d?.rawWeapon),
      drug: num(d?.rawDrug),
      cigarette: num(d?.rawCigarette),
      alcohol: num(d?.rawAlcohol),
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
  const flags: NosmaiVideoFlag[] = Array.isArray(d?.flags)
    ? d.flags.map((x: any) => ({
        timestampMs: num(x?.timestampMs),
        category: cat(x?.category),
        confidence: num(x?.confidence),
      }))
    : [];
  return {
    isUnsafe: !!d?.isUnsafe,
    categories: Array.isArray(d?.categories) ? d.categories.map(cat) : [],
    flags,
    framesAnalyzed: num(d?.framesAnalyzed),
    nsfw: NSFW_VERDICT[num(d?.nsfw)] ?? 'safe',
    nsfwFlaggedMs: Array.isArray(d?.nsfwFlaggedMs) ? d.nsfwFlaggedMs.map(num) : [],
  };
}
