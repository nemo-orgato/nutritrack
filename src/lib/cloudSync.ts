import type { CustomFood, DayData, Settings, WeightEntry } from '../store/types';
import { defaultSettings } from '../store/types';
import { getSupabase } from './supabase';

type ProfileRow = {
  id: string;
  calorie_goal: number;
  protein_goal: number;
  carbs_goal: number;
  fat_goal: number;
  name: string;
  height: string;
  weight_unit: string;
};

function mapProfile(row: ProfileRow | null): Settings {
  if (!row) return { ...defaultSettings };
  const unit = row.weight_unit === 'lbs' ? 'lbs' : 'kg';
  return {
    calorieGoal: row.calorie_goal,
    proteinGoal: row.protein_goal,
    carbsGoal: row.carbs_goal,
    fatGoal: row.fat_goal,
    name: row.name ?? '',
    height: row.height ?? '',
    unit,
  };
}

export async function fetchCloudSnapshot(userId: string): Promise<{
  days: Record<string, DayData>;
  weights: Record<string, WeightEntry>;
  settings: Settings;
  customFoods: CustomFood[];
}> {
  const sb = getSupabase();
  const [profileRes, daysRes, weightsRes, foodsRes] = await Promise.all([
    sb.from('profiles').select('*').eq('id', userId).maybeSingle(),
    sb.from('day_entries').select('date_key, payload').eq('user_id', userId),
    sb.from('weight_entries').select('date_key, value_kg, note').eq('user_id', userId),
    sb.from('custom_foods').select('*').eq('user_id', userId).order('position', { ascending: true }),
  ]);

  if (profileRes.error) throw profileRes.error;
  if (daysRes.error) throw daysRes.error;
  if (weightsRes.error) throw weightsRes.error;
  if (foodsRes.error) throw foodsRes.error;

  const settings = mapProfile(profileRes.data as ProfileRow | null);

  const days: Record<string, DayData> = {};
  for (const row of daysRes.data ?? []) {
    const key = row.date_key as string;
    days[key] = row.payload as DayData;
  }

  const weights: Record<string, WeightEntry> = {};
  for (const row of weightsRes.data ?? []) {
    const key = row.date_key as string;
    weights[key] = {
      value: Number(row.value_kg),
      note: row.note ?? '',
    };
  }

  const customFoods: CustomFood[] = (foodsRes.data ?? []).map((r) => ({
    id: r.id as string,
    name: r.name as string,
    calories: r.calories as number,
    serving: (r.serving as string) ?? '1 serving',
    protein: Number(r.protein ?? 0),
    carbs: Number(r.carbs ?? 0),
    fat: Number(r.fat ?? 0),
  }));

  return { days, weights, settings, customFoods };
}

export async function upsertDay(userId: string, dateKey: string, day: DayData): Promise<void> {
  const sb = getSupabase();
  const { error } = await sb.from('day_entries').upsert(
    {
      user_id: userId,
      date_key: dateKey,
      payload: day as unknown as Record<string, unknown>,
      updated_at: new Date().toISOString(),
    },
    { onConflict: 'user_id,date_key' },
  );
  if (error) throw error;
}

export async function upsertWeight(userId: string, dateKey: string, entry: WeightEntry): Promise<void> {
  const sb = getSupabase();
  const { error } = await sb.from('weight_entries').upsert(
    {
      user_id: userId,
      date_key: dateKey,
      value_kg: entry.value,
      note: entry.note,
      updated_at: new Date().toISOString(),
    },
    { onConflict: 'user_id,date_key' },
  );
  if (error) throw error;
}

export async function deleteWeightRow(userId: string, dateKey: string): Promise<void> {
  const sb = getSupabase();
  const { error } = await sb.from('weight_entries').delete().eq('user_id', userId).eq('date_key', dateKey);
  if (error) throw error;
}

export async function upsertProfile(userId: string, settings: Settings): Promise<void> {
  const sb = getSupabase();
  const { error } = await sb
    .from('profiles')
    .update({
      calorie_goal: settings.calorieGoal,
      protein_goal: settings.proteinGoal,
      carbs_goal: settings.carbsGoal,
      fat_goal: settings.fatGoal,
      name: settings.name,
      height: settings.height,
      weight_unit: settings.unit,
      updated_at: new Date().toISOString(),
    })
    .eq('id', userId);
  if (error) throw error;
}

export async function insertCustomFood(
  userId: string,
  food: CustomFood & { id: string },
  position: number,
): Promise<void> {
  const sb = getSupabase();
  const { error } = await sb.from('custom_foods').upsert(
    {
      id: food.id,
      user_id: userId,
      name: food.name,
      calories: food.calories,
      serving: food.serving,
      protein: food.protein,
      carbs: food.carbs,
      fat: food.fat,
      position,
      updated_at: new Date().toISOString(),
    },
    { onConflict: 'id' },
  );
  if (error) throw error;
}

export async function deleteCustomFoodRow(userId: string, id: string): Promise<void> {
  const sb = getSupabase();
  const { error } = await sb.from('custom_foods').delete().eq('user_id', userId).eq('id', id);
  if (error) throw error;
}

export async function clearUserTables(userId: string): Promise<void> {
  const sb = getSupabase();
  await sb.from('day_entries').delete().eq('user_id', userId);
  await sb.from('weight_entries').delete().eq('user_id', userId);
  await sb.from('custom_foods').delete().eq('user_id', userId);
  await sb
    .from('profiles')
    .update({
      calorie_goal: defaultSettings.calorieGoal,
      protein_goal: defaultSettings.proteinGoal,
      carbs_goal: defaultSettings.carbsGoal,
      fat_goal: defaultSettings.fatGoal,
      name: '',
      height: '',
      weight_unit: 'kg',
      updated_at: new Date().toISOString(),
    })
    .eq('id', userId);
}
