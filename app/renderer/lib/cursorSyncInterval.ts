/** Mirror of src/cursor-sync-interval.ts for the Settings dropdown. */
export const CURSOR_SYNC_INTERVAL_PRESETS = [1, 5, 15, 30, 60] as const
export const CURSOR_SYNC_INTERVAL_DEFAULT_MINUTES = 60
export const CURSOR_SYNC_INTERVAL_MIN_MINUTES = 1
export const CURSOR_SYNC_INTERVAL_MAX_MINUTES = 24 * 60

export function resolveCursorSyncIntervalMinutes(value: unknown): number {
  const n = typeof value === 'number' ? value : typeof value === 'string' ? Number(value) : NaN
  if (!Number.isFinite(n)) return CURSOR_SYNC_INTERVAL_DEFAULT_MINUTES
  return Math.min(CURSOR_SYNC_INTERVAL_MAX_MINUTES, Math.max(CURSOR_SYNC_INTERVAL_MIN_MINUTES, Math.round(n)))
}

export function isCursorSyncIntervalPreset(minutes: number): boolean {
  return (CURSOR_SYNC_INTERVAL_PRESETS as readonly number[]).includes(minutes)
}
