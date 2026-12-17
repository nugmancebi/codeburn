import { describe, expect, it } from 'vitest'

import {
  CURSOR_SYNC_INTERVAL_DEFAULT_MINUTES,
  cursorSyncIntervalMs,
  cursorSyncJitterMs,
  isCursorSyncIntervalPreset,
  resolveCursorSyncIntervalMinutes,
} from '../src/cursor-sync-interval.js'

describe('cursor sync interval', () => {
  it('defaults, clamps, and keeps presets distinct from custom minutes', () => {
    expect(resolveCursorSyncIntervalMinutes(undefined)).toBe(CURSOR_SYNC_INTERVAL_DEFAULT_MINUTES)
    expect(resolveCursorSyncIntervalMinutes('15')).toBe(15)
    expect(resolveCursorSyncIntervalMinutes(0)).toBe(1)
    expect(resolveCursorSyncIntervalMinutes(10_000)).toBe(1440)
    expect(resolveCursorSyncIntervalMinutes(12.4)).toBe(12)
    expect(cursorSyncIntervalMs(15)).toBe(15 * 60_000)
    expect(isCursorSyncIntervalPreset(15)).toBe(true)
    expect(isCursorSyncIntervalPreset(12)).toBe(false)
  })

  it('keeps the original 5-minute jitter at the default hour and a smaller spread on shorter intervals', () => {
    expect(cursorSyncJitterMs(60 * 60_000)).toBe(5 * 60_000)
    expect(cursorSyncJitterMs(15 * 60_000)).toBe(90_000)
    expect(cursorSyncJitterMs(60_000)).toBe(6_000)
  })
})
