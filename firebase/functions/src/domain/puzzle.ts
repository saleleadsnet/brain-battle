// Puzzle records (GDD §3). `PublicPuzzle` is what a player may see: it never
// has `accepted` or `explanation`.

export const CATEGORIES = ['memory', 'number_logic', 'odd_one_out', 'logic', 'reaction'] as const;
export type Category = (typeof CATEGORIES)[number];
export type AnswerFormat = 'mcq' | 'multi_select' | 'single_tap' | 'reaction';

export interface PublicPuzzle {
  id: string;
  category: Category;
  pool: 'competitive';
  difficulty: number;
  locale: string;
  status: 'approved';
  prompt: string;
  content: Record<string, any>;
  answerFormat: AnswerFormat;
  options: string[];
  timeLimitMs: number;
  parMs: number;
  rev: number;
}

export interface FullPuzzle extends PublicPuzzle {
  accepted: string[];
  explanation: string;
}

/** Copies the allowed fields one by one, so a new private field can't leak. */
export function toPublic(p: PublicPuzzle): PublicPuzzle {
  return {
    id: p.id,
    category: p.category,
    pool: 'competitive',
    difficulty: p.difficulty,
    locale: p.locale,
    status: 'approved',
    prompt: p.prompt,
    content: p.content,
    answerFormat: p.answerFormat,
    options: p.options,
    timeLimitMs: p.timeLimitMs,
    parMs: p.parMs,
    rev: p.rev,
  };
}

/** Time the content is shown before the answer clock starts (Memory only). */
export function displayMs(p: PublicPuzzle): number {
  if (p.content.type === 'memory_grid') return p.content.displayMs;
  if (p.content.type === 'memory_sequence') return p.content.items.length * p.content.itemMs;
  return 0;
}

const isInt = (v: unknown, min: number, max: number): v is number =>
  Number.isInteger(v) && (v as number) >= min && (v as number) <= max;

const cellSignature = (c: any): string => {
  const rotates = ['triangle', 'arrow', 'moon'].includes(c.shape);
  return [c.shape, rotates ? (c.rotation ?? 0) % 360 : 0, c.fill ?? 'solid', c.count ?? 1].join('|');
};

/**
 * Structural checks for a competitive puzzle before it is imported: the same
 * rules as app/lib/domain/puzzle_validator.dart that affect grading.
 */
export function validatePuzzle(p: any): string[] {
  const issues: string[] = [];
  const check = (ok: boolean, message: string) => {
    if (!ok) issues.push(`${p?.id}: ${message}`);
  };
  if (!p || typeof p !== 'object') return ['not an object'];
  check(typeof p.id === 'string' && /^[a-z]+-\d{6}$/.test(p.id), 'bad id');
  check(CATEGORIES.includes(p.category), 'unknown category');
  check(p.pool === 'competitive', 'pool must be competitive');
  check(p.status === 'approved', 'not approved (human review first)');
  check(isInt(p.difficulty, 1, 3), 'difficulty must be 1–3');
  check(isInt(p.rev, 1, 1e6), 'rev must be ≥ 1');
  check(typeof p.locale === 'string', 'missing locale');
  const limit = p.category === 'logic' ? 300 : 120;
  check(typeof p.prompt === 'string' && p.prompt.trim().length > 0 && p.prompt.length <= limit, 'bad prompt');
  check(typeof p.explanation === 'string' && p.explanation.trim().length > 0 && p.explanation.length <= 220, 'bad explanation');
  check(isInt(p.timeLimitMs, 1, 600_000) && isInt(p.parMs, 1, p.timeLimitMs - 1), 'bad timing');
  const c = p.content;
  if (!c || typeof c !== 'object' || !Array.isArray(p.accepted) || !Array.isArray(p.options)) {
    return [...issues, `${p.id}: missing content, accepted or options`];
  }
  const expected: Record<string, [string, string]> = {
    memory_grid: ['memory', 'multi_select'],
    memory_sequence: ['memory', 'mcq'],
    sequence: ['number_logic', 'mcq'],
    operator: ['number_logic', 'mcq'],
    chain: ['number_logic', 'mcq'],
    odd_one_out: ['odd_one_out', 'single_tap'],
    text: ['logic', 'mcq'],
    reaction: ['reaction', 'reaction'],
  };
  const [category, format] = expected[c.type] ?? [];
  check(category === p.category && format === p.answerFormat, 'content type does not fit');
  if (p.answerFormat === 'mcq') {
    check(p.options.length >= 3 && p.options.length <= 4, 'needs 3–4 options');
    check(new Set(p.options).size === p.options.length, 'duplicate options');
    check(p.options.every((o: unknown) => typeof o === 'string' && o.trim() !== '' && o.length <= 40), 'bad option');
    check(p.accepted.length === 1 && p.options.includes(p.accepted[0]), 'needs one accepted option');
  }
  if (c.type === 'memory_sequence') {
    check(Array.isArray(c.items) && c.items.length >= 3 && c.items.length <= 8, 'bad sequence');
    check(isInt(c.itemMs, 400, 3000), 'bad itemMs');
    check(c.items?.[c.askPosition - 1] === p.accepted[0], 'accepted is not the asked symbol');
  }
  if (c.type === 'memory_grid') {
    const cells = c.rows * c.cols;
    check(isInt(c.rows, 2, 5) && isInt(c.cols, 2, 5), 'bad grid');
    check(isInt(c.displayMs, 1000, 10_000), 'bad displayMs');
    const t = Array.isArray(c.targets) ? c.targets : [];
    check(t.length > 0 && t.length < cells && new Set(t).size === t.length, 'bad targets');
    check(t.every((x: unknown) => isInt(x, 0, cells - 1)), 'target out of range');
    check([...t].map(String).sort().join() === [...p.accepted].sort().join(), 'accepted must equal targets');
  }
  if (c.type === 'odd_one_out') {
    const cells = Array.isArray(c.cells) ? c.cells : [];
    check(isInt(c.size, 3, 4) && cells.length === c.size * c.size, 'bad grid');
    const groups = Map.groupBy(cells, cellSignature);
    const odd = [...groups.values()].filter((g) => g.length === 1);
    check(groups.size === 2 && odd.length === 1, 'needs exactly one odd tile');
    check(p.accepted.length === 1 && p.accepted[0] === String(cells.indexOf(odd[0]?.[0])), 'accepted is not the odd tile');
  }
  if (c.type === 'reaction') {
    check(Array.isArray(c.delaysMs) && c.delaysMs.length === 5 && c.trials === 5, 'needs 5 trials');
    check((c.delaysMs ?? []).every((d: unknown) => isInt(d, 1000, 3000)), 'bad delays');
    check(p.timeLimitMs === 800 && p.parMs === 250, 'bad reaction timing');
  }
  return issues;
}

/** What makes two puzzles "the same" for players (validator `contentKey`). */
export function contentKey(p: any): string {
  const sorted = (v: any): any =>
    Array.isArray(v)
      ? v.map(sorted)
      : v && typeof v === 'object'
        ? Object.fromEntries(Object.keys(v).sort().map((k) => [k, sorted(v[k])]))
        : v;
  return JSON.stringify([
    p.category,
    String(p.prompt).trim().toLowerCase(),
    sorted(p.content),
    [...(p.options ?? [])].sort(),
    [...(p.accepted ?? [])].sort(),
  ]);
}
