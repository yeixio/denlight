import { describe, expect, it } from 'vitest'
import { clearLocalSettings } from './ResetSettings'

describe('clearLocalSettings', () => {
  it('clears this browser’s choices and keeps what’s playing and per-title fixes', () => {
    localStorage.clear()
    for (const k of ['lusoria.language', 'lusoria.audioDelay', 'lusoria.books.speed.3', 'lusoria.audioDelay.42', 'lusoria.music.3', 'lusoria.subtitleTiming.42'])
      localStorage.setItem(k, '1')
    clearLocalSettings()
    expect(Object.keys(localStorage).sort()).toEqual(['lusoria.audioDelay.42', 'lusoria.music.3', 'lusoria.subtitleTiming.42'])
  })
})
