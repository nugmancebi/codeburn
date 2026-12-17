/** Automatic Cursor usage-export cadence. Absent config means the historical 60 minutes. */
export const CURSOR_SYNC_INTERVAL_PRESETS = [1, 5, 15, 30, 60] as const
export const CURSOR_SYNC_INTERVAL_DEFAULT_MINUTES = 60
export const CURSOR_SYNC_INTERVAL_MIN_MINUTES = 1
export const CURSOR_SYNC_INTERVAL_MAX_MINUTES = 24 * 60
const DEFAULT_JITTER_MS = 5 * 60_000

export type CursorSyncIntervalMinutes = number

export function resolveCursorSyncIntervalMinutes(value: unknown): CursorSyncIntervalMinutes {
  const n = typeof value === 'number' ? value : typeof value === 'string' ? Number(value) : NaN
  if (!Number.isFinite(n)) return CURSOR_SYNC_INTERVAL_DEFAULT_MINUTES
  return Math.min(CURSOR_SYNC_INTERVAL_MAX_MINUTES, Math.max(CURSOR_SYNC_INTERVAL_MIN_MINUTES, Math.round(n)))
}

export function cursorSyncIntervalMs(minutes: unknown): number {
  return resolveCursorSyncIntervalMinutes(minutes) * 60_000
}

/** Keep the original 5-minute spread at the default hour; shorter cadences get a smaller spread. */
export function cursorSyncJitterMs(intervalMs: number): number {
  if (intervalMs >= CURSOR_SYNC_INTERVAL_DEFAULT_MINUTES * 60_000) return DEFAULT_JITTER_MS
  return Math.max(1_000, Math.min(DEFAULT_JITTER_MS, Math.floor(intervalMs / 10)))
}

export function isCursorSyncIntervalPreset(minutes: number): boolean {
  return (CURSOR_SYNC_INTERVAL_PRESETS as readonly number[]).includes(minutes)
}
