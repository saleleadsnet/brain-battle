// Sets up and checks the DEVELOPMENT Firebase project. It refuses any other
// project; production is a separate, manual step (docs/PHASE3_SETUP.md).
//
//   node firebase/dev.mjs config <google-services.json>   write config/dev.json
//   node firebase/dev.mjs login                           sign in to Firebase
//   node firebase/dev.mjs deploy                          rules, indexes, TTL, functions, hosting
//   node firebase/dev.mjs verify                          compare the project with this repository
import { spawnSync } from 'node:child_process';
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';

const PACKAGE = 'com.inodes.brainbattle.dev';
const REGION = 'us-central1';
const path = (p) => fileURLToPath(new URL(p, import.meta.url));
const CONFIG = path('../config/dev.json');
const readJson = (file) => JSON.parse(readFileSync(file, 'utf8').replace(/^\uFEFF/, ''));

export const isDevProject = (id) => /^[a-z][a-z0-9-]{4,28}[a-z0-9]$/.test(id) && id.split('-').includes('dev');

/** The app's settings, taken from the file Firebase offers for download. */
export function configFrom(services) {
  const client = services.client?.find((c) => c.client_info?.android_client_info?.package_name === PACKAGE);
  if (!client) throw new Error(`this file has no Android app ${PACKAGE}`);
  const { project_id: project, project_number: sender } = services.project_info;
  if (!isDevProject(project)) throw new Error(`${project} is not a development project: "dev" must be a part of its id`);
  const oauth = client.oauth_client ?? [];
  const web = oauth.find((c) => c.client_type === 3)?.client_id;
  if (!web) throw new Error('no web client ID: turn on Google sign-in in Authentication, then download the file again');
  if (!oauth.some((c) => c.client_type === 1)) {
    throw new Error('no Android client: add the SHA-1 of your signing key to the Android app, then download the file again');
  }
  return {
    FIREBASE_PROJECT_ID: project,
    FIREBASE_API_KEY: client.api_key[0].current_key,
    FIREBASE_APP_ID: client.client_info.mobilesdk_app_id,
    FIREBASE_SENDER_ID: sender,
    GOOGLE_SERVER_CLIENT_ID: web,
    FIREBASE_EMULATOR_HOST: '',
  };
}

/** Names of the functions index.ts deploys. */
export const functionNames = (source) =>
  [...source.matchAll(/^export const (\w+) = (?:callable|onSchedule)\(/gm)].map((m) => m[1]).sort();

const indexKey = (i) =>
  `${i.collectionGroup}: ${i.fields.filter((f) => f.fieldPath !== '__name__').map((f) => `${f.fieldPath} ${f.order}`).join(', ')}`;

export const ttlGroups = (spec) => spec.fieldOverrides.filter((f) => f.ttl).map((f) => f.collectionGroup).sort();

/** What [wanted] holds and [found] lacks. */
export const missing = (wanted, found) => wanted.filter((w) => !found.includes(w));

export const missingIndexes = (local, remote) => missing(local.indexes.map(indexKey), remote.indexes.map(indexKey));

/** Policies from `gcloud firestore fields ttls list`, as {group: state}. */
export const ttlStates = (fields) =>
  Object.fromEntries(
    fields.map((f) => [/collectionGroups\/([^/]+)\/fields\/expireAt$/.exec(f.name)?.[1], f.ttlConfig?.state]),
  );

function firebase(args, { json = false } = {}) {
  const cli = path('functions/node_modules/firebase-tools/lib/bin/firebase.js');
  if (!existsSync(cli)) throw new Error('first run: npm --prefix firebase/functions ci');
  const run = spawnSync(process.execPath, [cli, ...args, ...(json ? ['--json'] : [])], {
    cwd: path('.'),
    encoding: 'utf8',
    stdio: json ? ['ignore', 'pipe', 'inherit'] : 'inherit',
  });
  if (!json) {
    if (run.status !== 0) throw new Error(`firebase ${args[0]} failed`);
    return null;
  }
  const reply = JSON.parse(run.stdout.slice(run.stdout.indexOf('{')));
  if (reply.status !== 'success') throw new Error(`firebase ${args[0]}: ${reply.error}`);
  return reply.result;
}

function devConfig() {
  if (!existsSync(CONFIG)) throw new Error('config/dev.json does not exist yet: run "config" first');
  const config = readJson(CONFIG);
  if (!isDevProject(config.FIREBASE_PROJECT_ID)) {
    throw new Error(`${config.FIREBASE_PROJECT_ID} is not a development project; nothing was done`);
  }
  return config;
}

async function verify({ FIREBASE_PROJECT_ID: project, FIREBASE_API_KEY: key }) {
  let failed = false;
  const check = async (name, run) => {
    let [status, note] = ['PASS', ''];
    try {
      // A check that could not run returns the reason.
      const reason = await run();
      if (reason) [status, note] = ['NOT RUN', reason];
    } catch (e) {
      [status, note] = ['FAIL', e.message];
    }
    failed ||= status !== 'PASS';
    console.log(`${status}  ${name}${note && `: ${note}`}`);
  };
  const need = (ok, message) => {
    if (!ok) throw new Error(message);
  };
  const local = readJson(path('firestore.indexes.json'));

  await check(`Firestore is in ${REGION}`, () => {
    const db = firebase(['firestore:databases:get', '(default)', '--project', project], { json: true });
    need(db.locationId === REGION, db.locationId);
    need(db.type === 'FIRESTORE_NATIVE', db.type);
  });
  await check('Indexes', () => {
    const remote = firebase(['firestore:indexes', '--project', project], { json: true });
    const lost = missingIndexes(local, remote);
    need(lost.length === 0, `missing ${lost.join('; ')}`);
  });
  await check('TTL policies', () => {
    const args = ['firestore', 'fields', 'ttls', 'list', '--database=(default)', `--project=${project}`, '--format=json'];
    // gcloud is a .cmd file on Windows, which only a shell can start.
    const windows = process.platform === 'win32';
    const run = spawnSync('gcloud', windows ? args.map((a) => `"${a}"`) : args, { encoding: 'utf8', shell: windows });
    if (run.error || run.status !== 0) return 'gcloud is missing or not signed in (gcloud auth login)';
    const states = ttlStates(JSON.parse(run.stdout));
    const text = ttlGroups(local).map((g) => `${g} ${states[g] ?? 'MISSING'}`).join(', ');
    need(ttlGroups(local).every((g) => states[g] === 'ACTIVE'), `${text} (CREATING turns into ACTIVE by itself; check again later)`);
  });
  await check('Functions', () => {
    const live = firebase(['functions:list', '--project', project], { json: true });
    const wanted = functionNames(readFileSync(path('functions/src/index.ts'), 'utf8'));
    const lost = missing(wanted, live.map((f) => f.id));
    need(lost.length === 0, `missing ${lost.join(', ')}`);
    const elsewhere = live.filter((f) => f.region !== REGION).map((f) => `${f.id} in ${f.region}`);
    need(elsewhere.length === 0, elsewhere.join(', '));
  });

  const post = (url, body) =>
    fetch(url, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) });
  const auth = (action, body) => post(`https://identitytoolkit.googleapis.com/v1/accounts:${action}?key=${key}`, body);
  // A stranger with the public API key, but without our app.
  let idToken;
  await check('Anonymous sign-in is on', async () => {
    const reply = await auth('signUp', { returnSecureToken: true });
    const body = await reply.json();
    need(reply.ok, body.error?.message);
    idToken = body.idToken;
  });
  try {
    await check('Functions refuse a signed-in caller without App Check', async () => {
      need(idToken, 'no test user');
      const reply = await fetch(`https://${REGION}-${project}.cloudfunctions.net/getMyRank`, {
        method: 'POST',
        headers: { 'content-type': 'application/json', authorization: `Bearer ${idToken}` },
        body: JSON.stringify({ data: {} }),
      });
      need(reply.status === 401, `HTTP ${reply.status}`);
    });
    await check('Puzzles and answers cannot be read by a player', async () => {
      need(idToken, 'no test user');
      for (const name of ['puzzleAnswers', 'competitivePuzzles', 'dailyChallenges', 'challengeAttempts']) {
        const reply = await fetch(
          `https://firestore.googleapis.com/v1/projects/${project}/databases/(default)/documents/${name}?pageSize=1`,
          { headers: { authorization: `Bearer ${idToken}` } },
        );
        need(reply.status === 403, `${name}: HTTP ${reply.status}`);
      }
    });
  } finally {
    if (idToken) await auth('delete', { idToken });
  }
  await check('Account deletion page', async () => {
    const reply = await fetch(`https://${project}.web.app/delete-account`);
    need(reply.ok, `HTTP ${reply.status}`);
  });
  return !failed;
}

async function main([command, file]) {
  if (command === 'config') {
    if (!file) throw new Error('give the path of the downloaded google-services.json');
    const config = configFrom(readJson(file));
    writeFileSync(CONFIG, `${JSON.stringify(config, null, 2)}\n`);
    console.log(`Wrote config/dev.json for ${config.FIREBASE_PROJECT_ID}. Git ignores it. You can delete the downloaded file.`);
  } else if (command === 'login') {
    firebase(['login']);
  } else if (command === 'deploy') {
    const { FIREBASE_PROJECT_ID: project } = devConfig();
    firebase(['login:list']);
    console.log(`Deploying to ${project}`);
    firebase(['deploy', '--project', project, '--only', 'firestore,functions,hosting']);
  } else if (command === 'verify') {
    const config = devConfig();
    console.log(`Checking ${config.FIREBASE_PROJECT_ID}`);
    if (!(await verify(config))) process.exitCode = 1;
  } else {
    throw new Error('use: config <google-services.json> | login | deploy | verify');
  }
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  main(process.argv.slice(2)).catch((e) => {
    console.error(`Stopped: ${e.message}`);
    process.exitCode = 1;
  });
}
