import { describe, expect, it } from 'vitest'
import { clearLocalSettings } from './ResetSettings'

describe('clearLocalSettings', () => {
  it('clears this browser’s choices and keeps what’s playing and per-title fixes', () => {
    localStorage.clear()
    for (const k of ['denlight.language', 'denlight.audioDelay', 'denlight.books.speed.3', 'denlight.audioDelay.42', 'denlight.music.3', 'denlight.subtitleTiming.42'])
      localStorage.setItem(k, '1')
    clearLocalSettings()
    expect(Object.keys(localStorage).sort()).toEqual(['denlight.audioDelay.42', 'denlight.music.3', 'denlight.subtitleTiming.42'])
  })
})
