// Companion opening hours. Everything is Asia/Bangkok wall-clock time, which has
// no daylight saving, so a fixed UTC+7 offset is exact.

export const DEFAULT_OPENS_MINUTE = 11 * 60;
export const DEFAULT_CLOSES_MINUTE = 23 * 60;
export const HOURS_HORIZON_DAYS = 14;

const MINUTE_MS = 60_000;
const DAY_MS = 24 * 60 * MINUTE_MS;
const BANGKOK_OFFSET_MS = 7 * 60 * MINUTE_MS;

/** "11:00" or "23:30" to minutes after midnight. "24:00" is allowed for closing only. */
export function parseHm(value: string, allowMidnight: boolean): number | null {
  const match = /^(\d{2}):(\d{2})$/.exec(value);
  if (!match) return null;
  const hours = Number(match[1]);
  const minutes = Number(match[2]);
  if (minutes !== 0 && minutes !== 30) return null;
  const total = hours * 60 + minutes;
  if (hours === 24 && minutes === 0 && allowMidnight) return 24 * 60;
  if (hours > 23) return null;
  return total;
}

export function formatHm(minute: number): string {
  const hours = Math.floor(minute / 60);
  const minutes = minute % 60;
  return `${String(hours).padStart(2, "0")}:${String(minutes).padStart(2, "0")}`;
}

/** The instant at which the Bangkok calendar day containing `instant` begins. */
export function bangkokDayStart(instant: Date): Date {
  const shifted = instant.getTime() + BANGKOK_OFFSET_MS;
  return new Date(Math.floor(shifted / DAY_MS) * DAY_MS - BANGKOK_OFFSET_MS);
}

/** Minutes after Bangkok midnight for `instant`, measured from its own Bangkok day. */
export function minuteOfBangkokDay(instant: Date): number {
  return Math.round((instant.getTime() - bangkokDayStart(instant).getTime()) / MINUTE_MS);
}

/** The window for the Bangkok day starting at `dayStart`, opening and closing at the given minutes. */
export function windowFromDayStart(dayStart: Date, opensMinute: number, closesMinute: number): { startsAt: Date; endsAt: Date } {
  return {
    startsAt: new Date(dayStart.getTime() + opensMinute * MINUTE_MS),
    endsAt: new Date(dayStart.getTime() + closesMinute * MINUTE_MS),
  };
}

/** The Bangkok day start `offsetDays` after `dayStart`. */
export function addBangkokDays(dayStart: Date, offsetDays: number): Date {
  return new Date(dayStart.getTime() + offsetDays * DAY_MS);
}

/** Whether a booking on its Bangkok day sits inside the opening hours. */
export function insideHours(startsAt: Date, endsAt: Date, opensMinute: number, closesMinute: number): boolean {
  const dayStart = bangkokDayStart(startsAt);
  const startMinute = (startsAt.getTime() - dayStart.getTime()) / MINUTE_MS;
  const endMinute = (endsAt.getTime() - dayStart.getTime()) / MINUTE_MS;
  return startMinute >= opensMinute && endMinute <= closesMinute;
}
