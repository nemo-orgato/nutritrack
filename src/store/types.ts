export type MealName = 'Breakfast' | 'Lunch' | 'Dinner' | 'Snacks';

export interface FoodLogItem {
  name: string;
  calories: number;
  servings: number;
  protein: number;
  carbs: number;
  fat: number;
}

export interface Workout {
  type: string;
  duration: number;
  caloriesBurned: number;
  steps: number;
}

export interface DayData {
  meals: Record<MealName, FoodLogItem[]>;
  workout: Workout | null;
}

export interface WeightEntry {
  /** Always kilograms */
  value: number;
  note: string;
}

export interface Settings {
  calorieGoal: number;
  proteinGoal: number;
  carbsGoal: number;
  fatGoal: number;
  name: string;
  height: string;
  unit: 'kg' | 'lbs';
}

export interface CustomFood {
  /** Set when stored in Supabase */
  id?: string;
  name: string;
  calories: number;
  serving: string;
  protein: number;
  carbs: number;
  fat: number;
}

export const defaultSettings: Settings = {
  calorieGoal: 2000,
  proteinGoal: 150,
  carbsGoal: 200,
  fatGoal: 65,
  name: '',
  height: '',
  unit: 'kg',
};
