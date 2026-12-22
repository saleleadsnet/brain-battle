// Fills a running emulator with the fake pool and today's challenge, for the
// app's contract test (app/test_emulator).
import { clear, close, World } from '../emulator/helpers.ts';

await clear();
await new World(new Date().toISOString()).seed();
await close();
