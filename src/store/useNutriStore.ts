import { create } from 'zustand';
import { persist, createJSONStorage } from 'zustand/middleware';
import { addDaysToKey, dateKeyFromDate, startOfToday } from '../lib/dateKey';
import { emptyDay } from '../lib/domain';
import { isSupabaseConfigured } from '../lib/supabase';
import {
  clearUserTables,
  deleteCustomFoodRow,
  deleteWeightRow,
  insertCustomFood,
  upsertDay,
  upsertProfile,
  upsertWeight,
} from '../lib/cloudSync';
import type { CustomFood, DayData, FoodLogItem, MealName, Settings, WeightEntry, Workout } from './types';
import { defaultSettings } from './types';

const PERSIST_KEY = 'nutritrack_app_v1';

export interface NutriState {
  /** Supabase auth user id when logged in — not persisted */
  remoteUserId: string | null;
  days: Record<string, DayData>;
  weights: Record<string, WeightEntry>;
  settings: Settings;
  customFoods: CustomFood[];
  selectedDateKey: string;
  toastMessage: string | null;
}

const initialState: Omit<NutriState, 'remoteUserId'> & { remoteUserId: null } = {
  remoteUserId: null,
  days: {},
  weights: {},
  settings: { ...defaultSettings },
  customFoods: [],
  selectedDateKey: dateKeyFromDate(startOfToday()),
  toastMessage: null,
};

function tryMigrateLegacy(): string | null {
  try {
    const rawV2 = localStorage.getItem('nutritrack_v2');
    const rawSettings = localStorage.getItem('nutritrack_settings');
    const rawFoods = localStorage.getItem('nutritrack_foods');
    if (!rawV2 && !rawSettings && !rawFoods) return null;

    const days: Record<string, DayData> = {};
    let weights: Record<string, WeightEntry> = {};
    if (rawV2) {
      const v2 = JSON.parse(rawV2) as Record<string, unknown>;
      if (v2.weights && typeof v2.weights === 'object') {
        weights = { ...(v2.weights as Record<string, WeightEntry>) };
      }
      for (const k of Object.keys(v2)) {
        if (k === 'weights') continue;
        const day = v2[k] as DayData;
        if (day?.meals) days[k] = day;
      }
    }
    let settings = { ...defaultSettings };
    if (rawSettings) {
      const parsed = JSON.parse(rawSettings) as Partial<Settings>;
      settings = { ...defaultSettings, ...parsed };
      if (parsed.unit !== 'kg' && parsed.unit !== 'lbs') settings.unit = 'kg';
    }
    const customFoods: CustomFood[] = rawFoods ? JSON.parse(rawFoods) : [];
    const payload = {
      ...initialState,
      days,
      weights,
      settings,
      customFoods,
      selectedDateKey: dateKeyFromDate(startOfToday()),
      toastMessage: null,
    };
    return JSON.stringify({ state: payload, version: 1 });
  } catch {
    return null;
  }
}

const legacyAwareStorage = {
  getItem: (name: string): string | null => {
    const direct = localStorage.getItem(name);
    if (direct) return direct;
    if (name === PERSIST_KEY) return tryMigrateLegacy();
    return null;
  },
  setItem: (name: string, value: string) => localStorage.setItem(name, value),
  removeItem: (name: string) => localStorage.removeItem(name),
};

function pushDay(uid: string, dateKey: string, day: DayData) {
  if (!isSupabaseConfigured) return;
  void upsertDay(uid, dateKey, day).catch((err) => console.error('upsertDay', err));
}

function pushProfile(uid: string, settings: Settings) {
  if (!isSupabaseConfigured) return;
  void upsertProfile(uid, settings).catch((err) => console.error('upsertProfile', err));
}

function newFoodId(): string {
  if (typeof crypto !== 'undefined' && 'randomUUID' in crypto) {
    return crypto.randomUUID();
  }
  return `food-${Date.now()}-${Math.random().toString(36).slice(2)}`;
}

type Actions = {
  navigateDay: (delta: number) => void;
  setSelectedDateKey: (key: string) => void;
  addFoodToMeal: (dateKey: string, meal: MealName, item: FoodLogItem) => void;
  removeFoodFromMeal: (dateKey: string, meal: MealName, index: number) => void;
  setWorkout: (dateKey: string, workout: Workout | null) => void;
  addCustomFood: (food: CustomFood) => void;
  deleteCustomFood: (index: number) => void;
  setWeight: (dateKey: string, kg: number, note: string) => void;
  deleteWeight: (dateKey: string) => void;
  patchSettings: (patch: Partial<Settings>) => void;
  clearAll: () => void;
  showToast: (message: string) => void;
  clearToast: () => void;
  resetLocalState: () => void;
};

export const useNutriStore = create<NutriState & Actions>()(
  persist(
    (set, get) => ({
      ...initialState,

      navigateDay: (delta) => {
        set((s) => ({ selectedDateKey: addDaysToKey(s.selectedDateKey, delta) }));
      },

      setSelectedDateKey: (key) => set({ selectedDateKey: key }),

      addFoodToMeal: (dateKey, meal, item) => {
        const uid = get().remoteUserId;
        set((s) => {
          const day = s.days[dateKey] ?? emptyDay();
          const list = [...(day.meals[meal] ?? []), item];
          const next: DayData = { ...day, meals: { ...day.meals, [meal]: list } };
          if (uid) pushDay(uid, dateKey, next);
          return {
            days: {
              ...s.days,
              [dateKey]: next,
            },
          };
        });
      },

      removeFoodFromMeal: (dateKey, meal, index) => {
        const uid = get().remoteUserId;
        set((s) => {
          const day = s.days[dateKey];
          if (!day) return s;
          const arr = [...(day.meals[meal] ?? [])];
          arr.splice(index, 1);
          const next: DayData = { ...day, meals: { ...day.meals, [meal]: arr } };
          if (uid) pushDay(uid, dateKey, next);
          return {
            days: {
              ...s.days,
              [dateKey]: next,
            },
          };
        });
      },

      setWorkout: (dateKey, workout) => {
        const uid = get().remoteUserId;
        set((s) => {
          const day = s.days[dateKey] ?? emptyDay();
          const next: DayData = { ...day, workout };
          if (uid) pushDay(uid, dateKey, next);
          return {
            days: {
              ...s.days,
              [dateKey]: next,
            },
          };
        });
      },

      addCustomFood: (food) => {
        const uid = get().remoteUserId;
        const id = food.id ?? newFoodId();
        const row: CustomFood = { ...food, id };
        const position = get().customFoods.length;
        set((s) => ({ customFoods: [...s.customFoods, row] }));
        if (uid && isSupabaseConfigured) {
          void insertCustomFood(uid, row as CustomFood & { id: string }, position).catch((err) =>
            console.error('insertCustomFood', err),
          );
        }
      },

      deleteCustomFood: (index) => {
        const uid = get().remoteUserId;
        const food = get().customFoods[index];
        set((s) => ({
          customFoods: s.customFoods.filter((_, i) => i !== index),
        }));
        if (uid && food?.id && isSupabaseConfigured) {
          void deleteCustomFoodRow(uid, food.id).catch((err) => console.error('deleteCustomFoodRow', err));
        }
      },

      setWeight: (dateKey, kg, note) => {
        const uid = get().remoteUserId;
        const entry: WeightEntry = { value: kg, note };
        set((s) => ({
          weights: { ...s.weights, [dateKey]: entry },
        }));
        if (uid && isSupabaseConfigured) {
          void upsertWeight(uid, dateKey, entry).catch((err) => console.error('upsertWeight', err));
        }
      },

      deleteWeight: (dateKey) => {
        const uid = get().remoteUserId;
        set((s) => {
          const { [dateKey]: _, ...rest } = s.weights;
          return { weights: rest };
        });
        if (uid && isSupabaseConfigured) {
          void deleteWeightRow(uid, dateKey).catch((err) => console.error('deleteWeightRow', err));
        }
      },

      patchSettings: (patch) => {
        const uid = get().remoteUserId;
        set((s) => {
          const settings = { ...s.settings, ...patch };
          if (uid) pushProfile(uid, settings);
          return { settings };
        });
      },

      clearAll: () => {
        const uid = get().remoteUserId;
        if (uid && isSupabaseConfigured) {
          void clearUserTables(uid).catch((err) => console.error('clearUserTables', err));
        }
        localStorage.removeItem(PERSIST_KEY);
        localStorage.removeItem('nutritrack_v2');
        localStorage.removeItem('nutritrack_settings');
        localStorage.removeItem('nutritrack_foods');
        set({
          ...initialState,
          remoteUserId: uid,
          selectedDateKey: dateKeyFromDate(startOfToday()),
        });
      },

      showToast: (message) => {
        set({ toastMessage: message });
        window.setTimeout(() => get().clearToast(), 2200);
      },

      clearToast: () => set({ toastMessage: null }),

      resetLocalState: () => {
        localStorage.removeItem(PERSIST_KEY);
        localStorage.removeItem('nutritrack_v2');
        localStorage.removeItem('nutritrack_settings');
        localStorage.removeItem('nutritrack_foods');
        useNutriStore.persist.clearStorage();
        set({
          ...initialState,
          selectedDateKey: dateKeyFromDate(startOfToday()),
        });
      },
    }),
    {
      name: PERSIST_KEY,
      storage: createJSONStorage(() => legacyAwareStorage),
      partialize: (s) => ({
        days: s.days,
        weights: s.weights,
        settings: s.settings,
        customFoods: s.customFoods,
        selectedDateKey: s.selectedDateKey,
      }),
    },
  ),
);
