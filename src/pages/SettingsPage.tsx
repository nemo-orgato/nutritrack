import { useEffect, useState } from 'react';
import { getSupabase, isSupabaseConfigured } from '../lib/supabase';
import { useNutriStore } from '../store/useNutriStore';
import { Modal } from '../components/Modal';

export function SettingsPage() {
  const settings = useNutriStore((s) => s.settings);
  const patchSettings = useNutriStore((s) => s.patchSettings);
  const clearAll = useNutriStore((s) => s.clearAll);
  const showToast = useNutriStore((s) => s.showToast);

  const [goalOpen, setGoalOpen] = useState(false);
  const [macroOpen, setMacroOpen] = useState(false);
  const [profileOpen, setProfileOpen] = useState(false);

  const [goalInput, setGoalInput] = useState(String(settings.calorieGoal));
  const [mgProtein, setMgProtein] = useState(String(settings.proteinGoal));
  const [mgCarbs, setMgCarbs] = useState(String(settings.carbsGoal));
  const [mgFat, setMgFat] = useState(String(settings.fatGoal));
  const [profName, setProfName] = useState(settings.name);
  const [profHeight, setProfHeight] = useState(settings.height);

  useEffect(() => {
    setGoalInput(String(settings.calorieGoal));
    setMgProtein(String(settings.proteinGoal));
    setMgCarbs(String(settings.carbsGoal));
    setMgFat(String(settings.fatGoal));
    setProfName(settings.name);
    setProfHeight(settings.height);
  }, [settings]);

  function saveGoal() {
    const val = parseInt(goalInput, 10);
    if (!val) return;
    patchSettings({ calorieGoal: val });
    setGoalOpen(false);
    showToast(`Goal set to ${val} kcal`);
  }

  function saveMacroGoals() {
    patchSettings({
      proteinGoal: parseInt(mgProtein, 10) || 150,
      carbsGoal: parseInt(mgCarbs, 10) || 200,
      fatGoal: parseInt(mgFat, 10) || 65,
    });
    setMacroOpen(false);
    showToast('Macro goals saved!');
  }

  function saveProfile() {
    patchSettings({
      name: profName.trim(),
      height: profHeight.trim(),
    });
    setProfileOpen(false);
    showToast('Profile saved!');
  }

  function toggleUnit() {
    patchSettings({ unit: settings.unit === 'kg' ? 'lbs' : 'kg' });
  }

  function resetAll() {
    if (window.confirm('This will delete ALL your data. Are you sure?')) {
      clearAll();
      showToast('All data cleared');
    }
  }

  async function signOut() {
    try {
      if (isSupabaseConfigured) {
        await getSupabase().auth.signOut();
      }
      showToast('Signed out');
    } catch (e: unknown) {
      showToast(e instanceof Error ? e.message : 'Sign out failed');
    }
  }

  return (
    <div className="page">
      <div className="page-header">
        <div className="page-title">Settings</div>
        <div className="page-sub">Customize your goals</div>
      </div>

      <div className="section-title">Daily Goals</div>
      <div className="card">
        <button type="button" className="settings-row" onClick={() => setGoalOpen(true)}>
          <span className="settings-label">Calorie Goal</span>
          <span>
            <span className="settings-val">{settings.calorieGoal}</span> <span className="settings-arrow">›</span>
          </span>
        </button>
        <button type="button" className="settings-row" onClick={() => setMacroOpen(true)}>
          <span className="settings-label">Macro Goals</span>
          <span>
            <span className="settings-val">Protein / Carbs / Fat</span> <span className="settings-arrow">›</span>
          </span>
        </button>
      </div>

      <div className="section-title">Profile</div>
      <div className="card">
        <button type="button" className="settings-row" onClick={() => setProfileOpen(true)}>
          <span className="settings-label">Name</span>
          <span>
            <span className="settings-val">{settings.name?.trim() ? settings.name : 'Not set'}</span>{' '}
            <span className="settings-arrow">›</span>
          </span>
        </button>
        <button type="button" className="settings-row" onClick={() => setProfileOpen(true)}>
          <span className="settings-label">Height</span>
          <span>
            <span className="settings-val">{settings.height || '--'}</span> cm <span className="settings-arrow">›</span>
          </span>
        </button>
      </div>

      {isSupabaseConfigured && (
        <>
          <div className="section-title">Account</div>
          <div className="card">
            <button type="button" className="settings-row" onClick={() => void signOut()}>
              <span className="settings-label">Sign out</span>
              <span className="settings-arrow">›</span>
            </button>
          </div>
        </>
      )}

      <div className="section-title">App</div>
      <div className="card">
        <div className="settings-row" style={{ cursor: 'default' }}>
          <span className="settings-label">Weight Unit</span>
          <span style={{ display: 'flex', gap: 8, alignItems: 'center' }}>
            <span className="settings-val">{settings.unit}</span>
            <button
              type="button"
              className={'toggle' + (settings.unit === 'kg' ? ' on' : '')}
              onClick={toggleUnit}
              aria-label="Toggle kg or lbs — currently stored as kg internally"
            />
          </span>
        </div>
        <button type="button" className="settings-row" onClick={resetAll}>
          <span className="settings-label" style={{ color: 'var(--red)' }}>
            Reset All Data
          </span>
          <span className="settings-arrow">›</span>
        </button>
      </div>

      <div className="footer-brand">NutriTrack v1.0 • Built for you</div>

      <Modal id="goalModal" open={goalOpen} title="Set Calorie Goal" onClose={() => setGoalOpen(false)}>
        <div className="input-group">
          <div className="input-label">Daily Calories</div>
          <input className="inp" type="number" value={goalInput} onChange={(e) => setGoalInput(e.target.value)} placeholder="2000" />
        </div>
        <div style={{ display: 'flex', gap: 10, marginBottom: 14, flexWrap: 'wrap' }}>
          {([1500, 1800, 2000, 2500] as const).map((n) => (
            <button key={n} type="button" className="btn-sec" style={{ flex: 1, margin: 0 }} onClick={() => setGoalInput(String(n))}>
              {n}
            </button>
          ))}
        </div>
        <button type="button" className="btn-primary" onClick={saveGoal}>
          Save Goal
        </button>
        <button type="button" className="btn-sec" onClick={() => setGoalOpen(false)}>
          Cancel
        </button>
      </Modal>

      <Modal id="macroGoalModal" open={macroOpen} title="Set Macro Goals" onClose={() => setMacroOpen(false)}>
        <div className="inp-row">
          <div className="input-group">
            <div className="input-label">Protein (g)</div>
            <input className="inp" type="number" value={mgProtein} onChange={(e) => setMgProtein(e.target.value)} placeholder="150" />
          </div>
          <div className="input-group">
            <div className="input-label">Carbs (g)</div>
            <input className="inp" type="number" value={mgCarbs} onChange={(e) => setMgCarbs(e.target.value)} placeholder="200" />
          </div>
          <div className="input-group">
            <div className="input-label">Fat (g)</div>
            <input className="inp" type="number" value={mgFat} onChange={(e) => setMgFat(e.target.value)} placeholder="65" />
          </div>
        </div>
        <button type="button" className="btn-primary" onClick={saveMacroGoals}>
          Save
        </button>
        <button type="button" className="btn-sec" onClick={() => setMacroOpen(false)}>
          Cancel
        </button>
      </Modal>

      <Modal id="profileModal" open={profileOpen} title="Profile" onClose={() => setProfileOpen(false)}>
        <div className="input-group">
          <div className="input-label">Your Name</div>
          <input className="inp" value={profName} onChange={(e) => setProfName(e.target.value)} placeholder="e.g. Alex" />
        </div>
        <div className="input-group">
          <div className="input-label">Height (cm)</div>
          <input className="inp" type="number" value={profHeight} onChange={(e) => setProfHeight(e.target.value)} placeholder="175" />
        </div>
        <button type="button" className="btn-primary" onClick={saveProfile}>
          Save
        </button>
        <button type="button" className="btn-sec" onClick={() => setProfileOpen(false)}>
          Cancel
        </button>
      </Modal>
    </div>
  );
}
