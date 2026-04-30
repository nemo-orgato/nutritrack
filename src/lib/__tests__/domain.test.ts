import { describe, expect, it } from 'vitest';
import { dateKeyFromDate, startOfToday } from '../dateKey';
import {
  computeStreak,
  emptyDay,
  remainingCalories,
  totalFoodCalories,
  totalMacros,
} from '../domain';
import { defaultSettings } from '../../store/types';

describe('domain', () => {
  it('totals food calories and macros', () => {
    const day = emptyDay();
    day.meals.Breakfast.push({
      name: 'Eggs',
      calories: 200,
      servings: 1,
      protein: 20,
      carbs: 1,
      fat: 10,
    });
    expect(totalFoodCalories(day)).toBe(200);
    expect(totalMacros(day)).toEqual({ protein: 20, carbs: 1, fat: 10 });
  });

  it('remainingCalories accounts for exercise', () => {
    const day = emptyDay();
    day.meals.Lunch.push({
      name: 'Salad',
      calories: 400,
      servings: 1,
      protein: 10,
      carbs: 30,
      fat: 5,
    });
    day.workout = { type: 'Run', duration: 30, caloriesBurned: 200, steps: 5000 };
    const s = { ...defaultSettings, calorieGoal: 2000 };
    expect(remainingCalories(day, s)).toBe(2000 - 400 + 200);
  });

  it('computeStreak counts consecutive days with food from today', () => {
    const today = dateKeyFromDate(startOfToday());
    const y1 = addDaysString(today, -1);
    const y2 = addDaysString(today, -2);
    const d0 = emptyDay();
    d0.meals.Breakfast.push({
      name: 'x',
      calories: 100,
      servings: 1,
      protein: 0,
      carbs: 0,
      fat: 0,
    });
    const d1 = emptyDay();
    d1.meals.Breakfast.push({
      name: 'x',
      calories: 100,
      servings: 1,
      protein: 0,
      carbs: 0,
      fat: 0,
    });
    const days = { [today]: d0, [y1]: d1, [y2]: emptyDay() };
    expect(computeStreak(days, today)).toBe(2);
  });
});

function addDaysString(key: string, delta: number): string {
  const [y, m, d] = key.split('-').map(Number);
  const dt = new Date(y, m - 1, d);
  dt.setDate(dt.getDate() + delta);
  return dateKeyFromDate(dt);
}
