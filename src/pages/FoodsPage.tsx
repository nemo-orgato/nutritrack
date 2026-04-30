import { useState } from 'react';
import { useNutriStore } from '../store/useNutriStore';
import { Modal } from '../components/Modal';

export function FoodsPage() {
  const customFoods = useNutriStore((s) => s.customFoods);
  const addCustomFood = useNutriStore((s) => s.addCustomFood);
  const deleteCustomFood = useNutriStore((s) => s.deleteCustomFood);
  const showToast = useNutriStore((s) => s.showToast);

  const [open, setOpen] = useState(false);
  const [cfName, setCfName] = useState('');
  const [cfCal, setCfCal] = useState('');
  const [cfServing, setCfServing] = useState('');
  const [cfProtein, setCfProtein] = useState('');
  const [cfCarbs, setCfCarbs] = useState('');
  const [cfFat, setCfFat] = useState('');

  function saveCustomFood() {
    const name = cfName.trim();
    const cal = parseFloat(cfCal);
    if (!name || !cal) {
      showToast('Please fill name and calories');
      return;
    }
    addCustomFood({
      name,
      calories: cal,
      serving: cfServing.trim() || '1 serving',
      protein: parseFloat(cfProtein) || 0,
      carbs: parseFloat(cfCarbs) || 0,
      fat: parseFloat(cfFat) || 0,
    });
    setOpen(false);
    setCfName('');
    setCfCal('');
    setCfServing('');
    setCfProtein('');
    setCfCarbs('');
    setCfFat('');
    showToast(`"${name}" saved to library!`);
  }

  return (
    <div className="page">
      <div className="page-header">
        <div className="page-title">Food Library</div>
        <div className="page-sub">Your custom foods</div>
      </div>
      <button type="button" className="btn-primary" style={{ marginBottom: 16 }} onClick={() => setOpen(true)}>
        + Create Custom Food
      </button>

      {customFoods.length === 0 ? (
        <div className="empty">
          <div className="empty-icon">🍱</div>
          <div className="empty-text">
            No custom foods yet.
            <br />
            Create your first one above!
          </div>
        </div>
      ) : (
        customFoods.map((f, i) => (
          <div
            key={f.id ?? `${f.name}-${i}`}
            className="card"
            style={{ marginBottom: 8, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}
          >
            <div>
              <div style={{ fontWeight: 600, fontSize: 15 }}>{f.name}</div>
              <div style={{ fontSize: 12, color: 'var(--muted2)', marginTop: 3 }}>
                {f.serving} · P:{f.protein}g C:{f.carbs}g F:{f.fat}g
              </div>
            </div>
            <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
              <div style={{ fontWeight: 700, color: 'var(--accent)', fontFamily: "'DM Mono', monospace" }}>{f.calories}</div>
              <button
                type="button"
                className="food-del"
                onClick={() => {
                  deleteCustomFood(i);
                  showToast(`"${f.name}" deleted`);
                }}
                aria-label={`Delete ${f.name}`}
              >
                ✕
              </button>
            </div>
          </div>
        ))
      )}

      <Modal id="addFoodModal" open={open} title="Create Custom Food" onClose={() => setOpen(false)}>
        <div className="input-group">
          <div className="input-label">Food Name</div>
          <input className="inp" value={cfName} onChange={(e) => setCfName(e.target.value)} placeholder="e.g. My Protein Shake" />
        </div>
        <div className="inp-row">
          <div className="input-group">
            <div className="input-label">Calories</div>
            <input className="inp" type="number" value={cfCal} onChange={(e) => setCfCal(e.target.value)} placeholder="200" />
          </div>
          <div className="input-group">
            <div className="input-label">Serving Size</div>
            <input className="inp" value={cfServing} onChange={(e) => setCfServing(e.target.value)} placeholder="1 scoop" />
          </div>
        </div>
        <div className="inp-row">
          <div className="input-group">
            <div className="input-label">Protein (g)</div>
            <input className="inp" type="number" value={cfProtein} onChange={(e) => setCfProtein(e.target.value)} placeholder="0" />
          </div>
          <div className="input-group">
            <div className="input-label">Carbs (g)</div>
            <input className="inp" type="number" value={cfCarbs} onChange={(e) => setCfCarbs(e.target.value)} placeholder="0" />
          </div>
          <div className="input-group">
            <div className="input-label">Fat (g)</div>
            <input className="inp" type="number" value={cfFat} onChange={(e) => setCfFat(e.target.value)} placeholder="0" />
          </div>
        </div>
        <button type="button" className="btn-primary" onClick={saveCustomFood}>
          Save Food
        </button>
        <button type="button" className="btn-sec" onClick={() => setOpen(false)}>
          Cancel
        </button>
      </Modal>
    </div>
  );
}
