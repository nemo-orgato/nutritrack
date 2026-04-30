import { describe, expect, it } from 'vitest';
import { addDaysToKey, dateKeyFromDate, parseDateKey } from '../dateKey';

describe('dateKey', () => {
  it('uses local calendar for dateKeyFromDate', () => {
    const d = new Date(2026, 3, 29); // Apr 29 2026 local
    expect(dateKeyFromDate(d)).toBe('2026-04-29');
  });

  it('round-trips with parseDateKey', () => {
    const k = '2026-01-05';
    expect(dateKeyFromDate(parseDateKey(k))).toBe(k);
  });

  it('addDaysToKey shifts local date', () => {
    expect(addDaysToKey('2026-04-29', -1)).toBe('2026-04-28');
    expect(addDaysToKey('2026-04-29', 1)).toBe('2026-04-30');
  });
});
