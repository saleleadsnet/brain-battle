import type { Auth } from 'firebase-admin/auth';
import type { DocumentReference, Firestore, Transaction } from 'firebase-admin/firestore';
import { Timestamp } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/https';
import type { FunctionsErrorCode } from 'firebase-functions/https';
import { AVATARS, generatedProfile } from './domain/names.ts';

/** What every handler needs. Tests pass their own clock. */
export interface Ctx {
  db: Firestore;
  auth: Auth;
  now: () => Date;
}

/** The verified caller, taken from the ID token and never from the payload. */
export interface Caller {
  uid: string;
  provider: 'anonymous' | 'google';
}

export interface Profile {
  displayName: string;
  avatarId: string;
  status: 'active' | 'banned' | 'deleting';
  providers: string[];
}

/** An error the app can act on; `reason` is stable, `message` is for logs. */
export function fail(code: FunctionsErrorCode, reason: string, message: string = reason): HttpsError {
  return new HttpsError(code, message, { reason });
}

export function payload(data: unknown, allowed: readonly string[]): Record<string, unknown> {
  if (typeof data !== 'object' || data === null || Array.isArray(data)) {
    throw fail('invalid-argument', 'bad-request', 'payload must be an object');
  }
  const extra = Object.keys(data).filter((k) => !allowed.includes(k));
  if (extra.length > 0) throw fail('invalid-argument', 'bad-request', 'unknown fields');
  return data as Record<string, unknown>;
}

export function stringField(data: Record<string, unknown>, key: string, pattern: RegExp): string {
  const v = data[key];
  if (typeof v !== 'string' || !pattern.test(v)) throw fail('invalid-argument', 'bad-request', `bad ${key}`);
  return v;
}

export const userRef = (ctx: Ctx, uid: string): DocumentReference => ctx.db.collection('users').doc(uid);

function checkActive(p: Profile | undefined): Profile {
  if (!p) throw fail('failed-precondition', 'no-profile');
  if (p.status === 'banned') throw fail('permission-denied', 'banned');
  if (p.status !== 'active') throw fail('failed-precondition', 'account-deleting');
  return p;
}

/** Reads the profile inside a transaction, so a ban or deletion that lands in
 *  between still stops the write. */
export async function activeProfile(ctx: Ctx, tx: Transaction, uid: string): Promise<Profile> {
  return checkActive((await tx.get(userRef(ctx, uid))).data() as Profile | undefined);
}

/** Returns the caller's profile, creating it on first use. */
export async function ensureProfile(ctx: Ctx, caller: Caller): Promise<Profile> {
  const ref = userRef(ctx, caller.uid);
  const existing = (await ref.get()).data() as Profile | undefined;
  if (existing) {
    checkActive(existing);
    // A guest who linked Google keeps the same uid; only the provider changes.
    if (!existing.providers.includes(caller.provider) && caller.provider === 'google') {
      await ref.update({ providers: ['google'] });
      existing.providers = ['google'];
    }
    return existing;
  }
  // An ID token stays valid for up to an hour after its account is deleted;
  // it must not bring the profile back.
  try {
    await ctx.auth.getUser(caller.uid);
  } catch (e) {
    if ((e as { code?: string }).code === 'auth/user-not-found') {
      throw fail('unauthenticated', 'account-deleted');
    }
    throw e;
  }
  const profile: Profile = {
    ...generatedProfile(caller.uid),
    status: 'active',
    providers: [caller.provider],
  };
  try {
    await ref.create({
      ...profile,
      createdAt: Timestamp.fromDate(ctx.now()),
      settings: {},
    });
    return profile;
  } catch (e) {
    if ((e as { code?: number }).code !== 6) throw e; // 6 = ALREADY_EXISTS (two first calls at once)
    return checkActive((await ref.get()).data() as Profile | undefined);
  }
}

export const isAvatar = (v: unknown): v is string => (AVATARS as readonly unknown[]).includes(v);

const HOUR = 3_600_000;

/** Calls allowed per window for each user. */
const LIMITS = {
  startAttempt: { max: 60, windowMs: HOUR },
  createFriendChallenge: { max: 20, windowMs: 24 * HOUR },
  getFriendChallenge: { max: 30, windowMs: HOUR / 6 },
  updateProfile: { max: 10, windowMs: 24 * HOUR },
  getMyRank: { max: 120, windowMs: HOUR },
  syncProgress: { max: 60, windowMs: HOUR },
  // Play requests that did nothing new: repeats and refusals (see `play`).
  repeat: { max: 120, windowMs: HOUR },
} as const;

/** Counts one call in a fixed window (fixed UTC windows) and rejects it over the limit. */
export async function rateLimit(ctx: Ctx, uid: string, action: keyof typeof LIMITS): Promise<void> {
  const { max, windowMs } = LIMITS[action];
  const now = ctx.now().getTime();
  const window = Math.floor(now / windowMs);
  const ref = ctx.db.collection('rateLimits').doc(uid);
  await ctx.db.runTransaction(async (tx) => {
    const entry = (await tx.get(ref)).get(action) as { window: number; count: number } | undefined;
    const count = entry?.window === window ? entry.count : 0;
    if (count >= max) throw fail('resource-exhausted', 'rate-limited');
    tx.set(
      ref,
      { [action]: { window, count: count + 1 }, expireAt: Timestamp.fromMillis(now + 2 * 24 * HOUR) },
      { merge: true },
    );
  });
}
