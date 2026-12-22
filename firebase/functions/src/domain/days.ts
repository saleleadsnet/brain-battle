// UTC days and ISO weeks. Everything is keyed by the UTC date, so daylight
// saving and local time zones never move a day boundary.

export const DAY_MS = 86_400_000;

export function dateKeyFor(instant: Date): string {
  return instant.toISOString().slice(0, 10);
}

/** UTC midnight of a `YYYY-MM-DD` key, or null if it is not a real date. */
export function parseDateKey(key: unknown): Date | null {
  if (typeof key !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(key)) return null;
  const date = new Date(`${key}T00:00:00.000Z`);
  return Number.isNaN(date.getTime()) || dateKeyFor(date) !== key ? null : date;
}

export function addDays(key: string, days: number): string {
  return dateKeyFor(new Date(Date.parse(`${key}T00:00:00.000Z`) + days * DAY_MS));
}

/** ISO weekday, 1 = Monday. */
export function weekdayOf(key: string): number {
  return new Date(`${key}T00:00:00.000Z`).getUTCDay() || 7;
}

/** ISO 8601 week key such as `2027-W01` (weeks start on Monday). */
export function isoWeekKey(key: string): string {
  // The week belongs to the year that holds its Thursday.
  const thursday = new Date(`${addDays(key, 4 - weekdayOf(key))}T00:00:00.000Z`);
  const year = thursday.getUTCFullYear();
  const week = Math.floor((thursday.getTime() - Date.UTC(year, 0, 1)) / DAY_MS / 7) + 1;
  return `${year}-W${String(week).padStart(2, '0')}`;
}

/** First instant after the ISO week that contains [key]. */
export function isoWeekEnd(key: string): Date {
  return new Date(`${addDays(key, 8 - weekdayOf(key))}T00:00:00.000Z`);
}

/** Preferred and allowed difficulty per weekday (GDD §2, DECISIONS D-28). */
export function difficultyFor(key: string): { preferred: number; band: number[] } {
  const d = weekdayOf(key);
  if (d <= 2) return { preferred: 1, band: [1, 2] };
  if (d <= 4) return { preferred: 2, band: [2] };
  return { preferred: 3, band: [2, 3] };
}
