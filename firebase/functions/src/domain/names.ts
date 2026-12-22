import { fnv1a32 } from './hashing.ts';

const ADJECTIVES = ['Swift', 'Clever', 'Brave', 'Calm', 'Bright', 'Lucky', 'Quick', 'Happy', 'Keen', 'Sunny', 'Bold', 'Witty'];
const ANIMALS = ['Owl', 'Fox', 'Panda', 'Tiger', 'Koala', 'Otter', 'Lion', 'Falcon', 'Dolphin', 'Rabbit', 'Turtle', 'Eagle'];

/** Bundled avatars; the app draws them by id. */
export const AVATARS = ['owl', 'fox', 'panda', 'tiger', 'koala', 'frog', 'lion', 'octopus'] as const;

/** Default name such as "Swift Owl 42", so nobody has to type a name. */
export function generatedProfile(uid: string): { displayName: string; avatarId: string } {
  const h = fnv1a32(`bb-name|${uid}`);
  const name = `${ADJECTIVES[h % 12]} ${ANIMALS[(h >>> 8) % 12]} ${(h >>> 16) % 100}`;
  return { displayName: name, avatarId: AVATARS[(h >>> 24) % AVATARS.length]! };
}

// A short list of common abuse and staff-impersonation words. It catches the
// obvious cases only (threat T9 stays "medium"). Whole-word entries avoid
// blocking innocent names that merely contain the letters.
const BLOCKED_ANYWHERE = ['fuck', 'shit', 'bitch', 'nigger', 'nigga', 'faggot', 'whore', 'porn', 'hitler', 'nazi', 'bhenchod', 'behenchod', 'madarchod', 'chutiya', 'brainbattle'];
const BLOCKED_WORDS = ['ass', 'cunt', 'sex', 'dick', 'cock', 'rape', 'fag', 'slut', 'gandu', 'randi', 'admin', 'administrator', 'moderator', 'support', 'official'];
const LEET: Record<string, string> = { '0': 'o', '1': 'i', '3': 'e', '4': 'a', '5': 's', '7': 't', '8': 'b' };

/** The cleaned name, or a reason why it cannot be used. */
export function validateDisplayName(raw: unknown): { name: string } | { error: 'length' | 'characters' | 'blocked' } {
  if (typeof raw !== 'string') return { error: 'characters' };
  if (raw.length > 200) return { error: 'length' };
  const name = raw.normalize('NFKC').trim().replace(/\s+/g, ' ');
  const length = [...name].length;
  if (length < 3 || length > 20) return { error: 'length' };
  if (!/^[\p{L}\p{N}][\p{L}\p{M}\p{N} _.\-]*$/u.test(name)) return { error: 'characters' };
  const plain = name
    .normalize('NFD')
    .replace(/\p{M}/gu, '')
    .toLowerCase();
  // Read digits as letters ("sh1t"), but leave plain numbers ("Ali 455") alone.
  const words = plain
    .split(/[ _.\-]+/)
    .map((w) => (/\p{L}/u.test(w) ? w.replace(/[0134578]/g, (c) => LEET[c]!) : w));
  const joined = words.join('');
  const collapsed = joined.replace(/(.)\1+/g, '$1');
  if (BLOCKED_ANYWHERE.some((w) => joined.includes(w) || collapsed.includes(w))) return { error: 'blocked' };
  if (words.some((w) => BLOCKED_WORDS.includes(w)) || BLOCKED_WORDS.includes(joined)) return { error: 'blocked' };
  return { name };
}
