import { useMemo, useState } from 'react';
import { useNutriStore } from '../store/useNutriStore';
import { addDaysToKey, dateKeyFromDate, startOfToday } from '../lib/dateKey';
import {
  computeStreak,
  emptyDay,
  exerciseCalories,
  MEALS,
  remainingCalories,
  totalFoodCalories,
  totalMacros,
} from '../lib/domain';
import type { MealName } from '../store/types';
import { CalorieRing } from '../components/CalorieRing';
import { Modal } from '../components/Modal';

const ACTIVITIES = [
  'Running',
  'Walking',
  'Cycling',
  'Swimming',
  'Gym / Weight Training',
  'Yoga',
  'Other',
] as const;

function navLabel(selectedKey: string): string {
  const todayKey = dateKeyFromDate(startOfToday());
  if (selectedKey === todayKey) return 'Today';
  const y = addDaysToKey(todayKey, -1);
  if (selectedKey === y) return 'Yesterday';
  return parseDateLabel(selectedKey);
}

function parseDateLabel(key: string): string {
  const [y, m, d] = key.split('-').map(Number);
  const dt = new Date(y, m - 1, d);
  return dt.toLocaleDateString('en-US', { month: 'short', day: 'numeric' });
}

export function HomePage() {
  const selectedDateKey = useNutriStore((s) => s.selectedDateKey);
  const navigateDay = useNutriStore((s) => s.navigateDay);
  const days = useNutriStore((s) => s.days);
  const settings = useNutriStore((s) => s.settings);
  const customFoods = useNutriStore((s) => s.customFoods);
  const addFoodToMeal = useNutriStore((s) => s.addFoodToMeal);
  const removeFoodFromMeal = useNutriStore((s) => s.removeFoodFromMeal);
  const setWorkout = useNutriStore((s) => s.setWorkout);
  const showToast = useNutriStore((s) => s.showToast);

  const [mealOpen, setMealOpen] = useState<Record<MealName, boolean>>({
    Breakfast: true,
    Lunch: true,
    Dinner: true,
    Snacks: true,
  });

  const [mealModalOpen, setMealModalOpen] = useState(false);
  const [mealTarget, setMealTarget] = useState<MealName>('Breakfast');
  const [mfName, setMfName] = useState('');
  const [mfCal, setMfCal] = useState('');
  const [mfServ, setMfServ] = useState('1');
  const [mfProtein, setMfProtein] = useState('');
  const [mfCarbs, setMfCarbs] = useState('');
  const [mfFat, setMfFat] = useState('');

  const [workoutOpen, setWorkoutOpen] = useState(false);
  const [wType, setWType] = useState<string>(ACTIVITIES[0]);
  const [wDur, setWDur] = useState('');
  const [wCal, setWCal] = useState('');
  const [wSteps, setWSteps] = useState('');

  const day = days[selectedDateKey] ?? emptyDay();

  const foodCals = totalFoodCalories(day);
  const exCals = exerciseCalories(day);
  const remain = remainingCalories(day, settings);
  const macros = totalMacros(day);

  const greeting = useMemo(() => {
    const h = new Date().getHours();
    const g = h < 12 ? 'Good morning' : h < 17 ? 'Good afternoon' : 'Good evening';
    const suffix = h < 12 ? ' ☀️' : h < 17 ? ' 👋' : ' 🌙';
    const name = settings.name?.trim();
    return g + (name ? `, ${name}` : '') + suffix;
  }, [settings.name]);

  const todayLine = useMemo(
    () => new Date().toLocaleDateString('en-US', { weekday: 'long', month: 'long', day: 'numeric' }),
    [],
  );

  const streak = useMemo(() => computeStreak(days, dateKeyFromDate(startOfToday())), [days]);

  function openAddToMeal(meal: MealName) {
    setMealTarget(meal);
    setMfName('');
    setMfCal('');
    setMfServ('1');
    setMfProtein('');
    setMfCarbs('');
    setMfFat('');
    setMealModalOpen(true);
  }

  function quickFill(idx: number) {
    const f = customFoods[idx];
    if (!f) return;
    setMfName(f.name);
    setMfCal(String(f.calories));
    setMfProtein(String(f.protein ?? 0));
    setMfCarbs(String(f.carbs ?? 0));
    setMfFat(String(f.fat ?? 0));
  }

  function logFoodToMeal() {
    const name = mfName.trim();
    const cal = parseFloat(mfCal);
    const serv = parseFloat(mfServ) || 1;
    if (!name || !cal) {
      showToast('Please fill name and calories');
      return;
    }
    const protein = parseFloat(mfProtein) || 0;
    const carbs = parseFloat(mfCarbs) || 0;
    const fat = parseFloat(mfFat) || 0;
    addFoodToMeal(selectedDateKey, mealTarget, {
      name,
      calories: Math.round(cal * serv),
      servings: serv,
      protein: Math.round(protein * serv),
      carbs: Math.round(carbs * serv),
      fat: Math.round(fat * serv),
    });
    setMealModalOpen(false);
    showToast(`Added ${name} to ${mealTarget}`);
  }

  function logWorkout() {
    const dur = parseInt(wDur, 10) || 0;
    const cal = parseInt(wCal, 10) || 0;
    const steps = parseInt(wSteps, 10) || 0;
    if (!dur && !cal) {
      showToast('Add duration or calories');
      return;
    }
    setWorkout(selectedDateKey, { type: wType, duration: dur, caloriesBurned: cal, steps });
    setWorkoutOpen(false);
    showToast(`${wType} logged!`);
  }

  function removeFood(meal: MealName, index: number) {
    removeFoodFromMeal(selectedDateKey, meal, index);
  }

  function toggleMeal(m: MealName) {
    setMealOpen((o) => ({ ...o, [m]: !o[m] }));
  }

  return (
    <div className="page">
      <div className="page-header">
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'flex-start' }}>
          <div>
            <div className="page-title">{greeting}</div>
            <div className="page-sub">{todayLine}</div>
          </div>
          <div className="chip">🔥 {streak} day streak</div>
        </div>
      </div>

      <div className="date-nav">
        <button type="button" className="date-nav-btn" onClick={() => navigateDay(-1)} aria-label="Previous day">
          ‹
        </button>
        <div className="date-nav-label">{navLabel(selectedDateKey)}</div>
        <button type="button" className="date-nav-btn" onClick={() => navigateDay(1)} aria-label="Next day">
          ›
        </button>
      </div>

      <div className="calorie-hero">
        <CalorieRing foodCals={foodCals} goal={settings.calorieGoal} />
        <div className="calorie-stats">
          <div className="cal-stat">
            <span className="cal-stat-label">Goal</span>
            <span className="cal-stat-val">{settings.calorieGoal}</span>
          </div>
          <div className="cal-stat">
            <span className="cal-stat-label">Food</span>
            <span className="cal-stat-val" style={{ color: 'var(--accent)' }}>
              {foodCals}
            </span>
          </div>
          <div className="cal-stat">
            <span className="cal-stat-label">Exercise</span>
            <span className="cal-stat-val" style={{ color: 'var(--green)' }}>
              -{exCals}
            </span>
          </div>
          <div className="cal-stat">
            <span className="cal-stat-label">Remaining</span>
            <span
              className="cal-stat-val"
              style={{ color: remain < 0 ? 'var(--red)' : 'var(--green)' }}
            >
              {remain}
            </span>
          </div>
        </div>
      </div>

      <div className="macro-row">
        <div className="macro-card">
          <div className="macro-val" style={{ color: '#60a5fa' }}>
            {Math.round(macros.protein)}g
          </div>
          <div className="macro-label">Protein</div>
          <div className="macro-bar">
            <div
              className="macro-bar-fill"
              style={{
                width: `${Math.min((macros.protein / settings.proteinGoal) * 100, 100)}%`,
                background: '#60a5fa',
              }}
            />
          </div>
        </div>
        <div className="macro-card">
          <div className="macro-val" style={{ color: '#a78bfa' }}>
            {Math.round(macros.carbs)}g
          </div>
          <div className="macro-label">Carbs</div>
          <div className="macro-bar">
            <div
              className="macro-bar-fill"
              style={{
                width: `${Math.min((macros.carbs / settings.carbsGoal) * 100, 100)}%`,
                background: '#a78bfa',
              }}
            />
          </div>
        </div>
        <div className="macro-card">
          <div className="macro-val" style={{ color: '#fb923c' }}>
            {Math.round(macros.fat)}g
          </div>
          <div className="macro-label">Fat</div>
          <div className="macro-bar">
            <div
              className="macro-bar-fill"
              style={{
                width: `${Math.min((macros.fat / settings.fatGoal) * 100, 100)}%`,
                background: '#fb923c',
              }}
            />
          </div>
        </div>
      </div>

      <div className="section-title">Activity</div>
      <div className="workout-row" style={{ marginBottom: 16 }}>
        <div className="workout-stat">
          <div className="workout-icon">👟</div>
          <div className="workout-val">{(day.workout?.steps ?? 0).toLocaleString()}</div>
          <div className="workout-unit">steps</div>
        </div>
        <div className="workout-stat">
          <div className="workout-icon">🔥</div>
          <div className="workout-val">{day.workout?.caloriesBurned ?? 0}</div>
          <div className="workout-unit">kcal burned</div>
        </div>
        <div className="workout-stat">
          <div className="workout-icon">⏱</div>
          <div className="workout-val">{day.workout?.duration ?? 0}</div>
          <div className="workout-unit">minutes</div>
        </div>
      </div>

      <p className="muted-hint">One activity per day — logging again replaces it for this date.</p>

      <button type="button" className="add-food-btn" style={{ marginBottom: 16 }} onClick={() => setWorkoutOpen(true)}>
        + Log Workout / Activity
      </button>

      <div className="section-title">Meals</div>
      {MEALS.map((meal) => {
        const items = day.meals[meal] ?? [];
        const mealCals = items.reduce((a, f) => a + f.calories, 0);
        const open = mealOpen[meal];
        return (
          <div key={meal} className="meal-section">
            <button type="button" className="meal-header" onClick={() => toggleMeal(meal)}>
              <span className="meal-name">{meal}</span>
              <span className="meal-cals">{mealCals} kcal</span>
            </button>
            <div className={'meal-body' + (open ? ' open' : '')}>
              {items.length === 0 ? (
                <div style={{ color: 'var(--muted)', fontSize: 13, padding: '4px 0 8px' }}>Nothing logged yet</div>
              ) : (
                items.map((f, i) => (
                  <div key={`${meal}-${i}`} className="food-item">
                    <div className="food-dot" />
                    <div className="food-info">
                      <div className="food-name">{f.name}</div>
                      <div className="food-detail">
                        {f.servings > 1 ? `${f.servings}x · ` : ''}P:{f.protein ?? 0}g C:{f.carbs ?? 0}g F:{f.fat ?? 0}g
                      </div>
                    </div>
                    <div className="food-cal">{f.calories}</div>
                    <button
                      type="button"
                      className="food-del"
                      onClick={(e) => {
                        e.stopPropagation();
                        removeFood(meal, i);
                      }}
                      aria-label={`Remove ${f.name}`}
                    >
                      ✕
                    </button>
                  </div>
                ))
              )}
              <button type="button" className="add-food-btn" onClick={() => openAddToMeal(meal)}>
                + Add Food
              </button>
            </div>
          </div>
        );
      })}

      <Modal id="mealFoodModal" open={mealModalOpen} title="Log Food" onClose={() => setMealModalOpen(false)}>
        <input type="hidden" value={mealTarget} readOnly />
        <div className="input-group">
          <div className="input-label">Food Name</div>
          <input className="inp" value={mfName} onChange={(e) => setMfName(e.target.value)} placeholder="e.g. Grilled Chicken" />
        </div>
        <div className="inp-row">
          <div className="input-group">
            <div className="input-label">Calories</div>
            <input className="inp" type="number" value={mfCal} onChange={(e) => setMfCal(e.target.value)} placeholder="250" />
          </div>
          <div className="input-group">
            <div className="input-label">Servings</div>
            <input className="inp" type="number" value={mfServ} onChange={(e) => setMfServ(e.target.value)} placeholder="1" />
          </div>
        </div>
        <div className="inp-row">
          <div className="input-group">
            <div className="input-label">Protein (g)</div>
            <input className="inp" type="number" value={mfProtein} onChange={(e) => setMfProtein(e.target.value)} placeholder="0" />
          </div>
          <div className="input-group">
            <div className="input-label">Carbs (g)</div>
            <input className="inp" type="number" value={mfCarbs} onChange={(e) => setMfCarbs(e.target.value)} placeholder="0" />
          </div>
          <div className="input-group">
            <div className="input-label">Fat (g)</div>
            <input className="inp" type="number" value={mfFat} onChange={(e) => setMfFat(e.target.value)} placeholder="0" />
          </div>
        </div>
        {customFoods.length > 0 && (
          <div style={{ marginBottom: 14 }}>
            <div className="input-label" style={{ marginBottom: 8 }}>
              Quick Pick from Library
            </div>
            {customFoods.map((f, i) => (
              <button
                key={f.name + i}
                type="button"
                className="btn-sec"
                style={{ marginBottom: 6, textAlign: 'left', padding: '10px 14px' }}
                onClick={() => quickFill(i)}
              >
                <strong>{f.name}</strong>{' '}
                <span style={{ color: 'var(--muted2)', fontSize: 12 }}>
                  — {f.calories} kcal / {f.serving}
                </span>
              </button>
            ))}
          </div>
        )}
        <button type="button" className="btn-primary" onClick={logFoodToMeal}>
          Add to Log
        </button>
        <button type="button" className="btn-sec" onClick={() => setMealModalOpen(false)}>
          Cancel
        </button>
      </Modal>

      <Modal id="workoutModal" open={workoutOpen} title="Log Activity" onClose={() => setWorkoutOpen(false)}>
        <div className="input-group">
          <div className="input-label">Activity Type</div>
          <select className="inp" value={wType} onChange={(e) => setWType(e.target.value)}>
            {ACTIVITIES.map((a) => (
              <option key={a} value={a}>
                {a}
              </option>
            ))}
          </select>
        </div>
        <div className="inp-row">
          <div className="input-group">
            <div className="input-label">Duration (min)</div>
            <input className="inp" type="number" value={wDur} onChange={(e) => setWDur(e.target.value)} placeholder="30" />
          </div>
          <div className="input-group">
            <div className="input-label">Calories Burned</div>
            <input className="inp" type="number" value={wCal} onChange={(e) => setWCal(e.target.value)} placeholder="200" />
          </div>
        </div>
        <div className="input-group">
          <div className="input-label">Steps (optional)</div>
          <input className="inp" type="number" value={wSteps} onChange={(e) => setWSteps(e.target.value)} placeholder="5000" />
        </div>
        <button type="button" className="btn-primary" onClick={logWorkout}>
          Save Activity
        </button>
        <button type="button" className="btn-sec" onClick={() => setWorkoutOpen(false)}>
          Cancel
        </button>
      </Modal>
    </div>
  );
}
