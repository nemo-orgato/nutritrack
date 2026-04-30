import { dateKeyFromDate, parseDateKey, startOfToday } from './dateKey';
import type { DayData, MealName, Settings } from '../store/types';

export const MEALS: MealName[] = ['Breakfast', 'Lunch', 'Dinner', 'Snacks'];

export function emptyDay(): DayData {
  return {
    meals: { Breakfast: [], Lunch: [], Dinner: [], Snacks: [] },
    workout: null,
  };
}

export function totalFoodCalories(day: DayData): number {
  return MEALS.reduce(
    (acc, m) => acc + (day.meals[m] ?? []).reduce((a, f) => a + f.calories, 0),
    0,
  );
}

export function totalMacros(day: DayData): { protein: number; carbs: number; fat: number } {
  return MEALS.reduce(
    (acc, m) => {
      for (const f of day.meals[m] ?? []) {
        acc.protein += f.protein ?? 0;
        acc.carbs += f.carbs ?? 0;
        acc.fat += f.fat ?? 0;
      }
      return acc;
    },
    { protein: 0, carbs: 0, fat: 0 },
  );
}

export function exerciseCalories(day: DayData): number {
  return day.workout?.caloriesBurned ?? 0;
}

export function remainingCalories(day: DayData, settings: Settings): number {
  return settings.calorieGoal - totalFoodCalories(day) + exerciseCalories(day);
}

/** Consecutive days ending today where total food calories > 0. */
export function computeStreak(
  days: Record<string, DayData>,
  todayKey: string = dateKeyFromDate(startOfToday()),
): number {
  let streak = 0;
  let check = parseDateKey(todayKey);
  for (let i = 0; i < 365; i++) {
    const k = dateKeyFromDate(check);
    const day = days[k];
    if (day && totalFoodCalories(day) > 0) {
      streak++;
      check.setDate(check.getDate() - 1);
    } else break;
  }
  return streak;
}

export function ringProgress(foodCals: number, goal: number): number {
  if (goal <= 0) return 0;
  return Math.min(foodCals / goal, 1);
}

export const RING_CIRCUMFERENCE = 289;

export function buildWeightChartSeries(
  weightsKg: Record<string, { value: number }>,
  endDate: Date = startOfToday(),
): { label: string; key: string; value: number | null }[] {
  const out: { label: string; key: string; value: number | null }[] = [];
  for (let i = 6; i >= 0; i--) {
    const d = new Date(endDate);
    d.setDate(d.getDate() - i);
    d.setHours(0, 0, 0, 0);
    const key = dateKeyFromDate(d);
    const label = d.toLocaleDateString('en-US', { weekday: 'short' });
    out.push({ label, key, value: weightsKg[key]?.value ?? null });
  }
  return out;
}
