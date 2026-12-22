import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { logger, setGlobalOptions } from 'firebase-functions';
import type { CallableRequest } from 'firebase-functions/https';
import { HttpsError, onCall } from 'firebase-functions/https';
import { onSchedule } from 'firebase-functions/scheduler';
import * as attempts from './attempts.ts';
import * as challenges from './challenges.ts';
import type { Caller, Ctx } from './context.ts';
import { fail } from './context.ts';
import * as leaderboard from './leaderboard.ts';
import * as profile from './profile.ts';
import { publishDailyChallenges as publish } from './publish.ts';

initializeApp();
// Instance caps, small memory and short timeouts bound the cost of abuse.
setGlobalOptions({ region: 'us-central1', maxInstances: 10, memory: '256MiB', timeoutSeconds: 30 });

const ctx: Ctx = { db: getFirestore(), auth: getAuth(), now: () => new Date() };

// The Firebase emulator has no App Check. Every deployed function demands it;
// there is deliberately no setting to turn it off.
const enforceAppCheck = process.env.FUNCTIONS_EMULATOR !== 'true';

type Handler<T> = (ctx: Ctx, caller: Caller, data: unknown) => Promise<T>;

function callable<T>(name: string, handler: Handler<T>, options: { maxInstances?: number } = {}) {
  return onCall({ enforceAppCheck, ...options }, async (request: CallableRequest<unknown>): Promise<T> => {
    const token = request.auth;
    if (!token) throw fail('unauthenticated', 'signed-out');
    const google = 'google.com' in (token.token.firebase.identities ?? {});
    try {
      return await handler(ctx, { uid: token.uid, provider: google ? 'google' : 'anonymous' }, request.data);
    } catch (e) {
      if (e instanceof HttpsError) throw e;
      // Details stay in the server log; the client gets a neutral error.
      logger.error(`${name} failed`, e);
      throw fail('internal', 'server-error');
    }
  });
}

export const startAttempt = callable('startAttempt', attempts.startAttempt);
export const markPuzzleStart = callable('markPuzzleStart', attempts.markPuzzleStart);
export const submitAnswer = callable('submitAnswer', attempts.submitAnswer);
export const submitAttempt = callable('submitAttempt', attempts.submitAttempt);
export const createFriendChallenge = callable('createFriendChallenge', challenges.createFriendChallenge, { maxInstances: 5 });
export const getFriendChallenge = callable('getFriendChallenge', challenges.getFriendChallenge, { maxInstances: 5 });
export const getMyRank = callable('getMyRank', leaderboard.getMyRank, { maxInstances: 5 });
export const updateProfile = callable('updateProfile', profile.updateProfile, { maxInstances: 5 });
export const syncProgress = callable('syncProgress', profile.syncProgress, { maxInstances: 5 });
export const deleteAccount = callable('deleteAccount', profile.deleteAccount, { maxInstances: 5 });

export const publishDailyChallenges = onSchedule(
  { schedule: '5 0 * * *', timeZone: 'Etc/UTC', maxInstances: 1, retryCount: 3 },
  async () => {
    logger.info('Published', { days: await publish(ctx) });
  },
);
