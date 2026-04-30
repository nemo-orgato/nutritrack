import { useMemo, useState } from 'react';
import { useNutriStore } from '../store/useNutriStore';
import { dateKeyFromDate, parseDateKey, startOfToday } from '../lib/dateKey';
import { buildWeightChartSeries } from '../lib/domain';
import { displayToKg, formatWeight, kgToDisplay } from '../lib/weightConvert';
import { Modal } from '../components/Modal';
import { WeightChart } from '../components/WeightChart';

export function WeightPage() {
  const weights = useNutriStore((s) => s.weights);
  const settings = useNutriStore((s) => s.settings);
  const setWeight = useNutriStore((s) => s.setWeight);
  const deleteWeight = useNutriStore((s) => s.deleteWeight);
  const showToast = useNutriStore((s) => s.showToast);

  const [open, setOpen] = useState(false);
  const [wInput, setWInput] = useState('');
  const [wNote, setWNote] = useState('');

  const todayKey = dateKeyFromDate(startOfToday());
  const unit = settings.unit === 'lbs' ? 'lbs' : 'kg';

  const sortedKeys = useMemo(() => Object.keys(weights).sort(), [weights]);

  const todayEntry = weights[todayKey];

  const prevKey = useMemo(() => {
    const before = sortedKeys.filter((k) => k < todayKey);
    return before.length ? before[before.length - 1] : null;
  }, [sortedKeys, todayKey]);

  const changeLine = useMemo(() => {
    if (!todayEntry) {
      return { text: "Tap to log today's weight", color: 'var(--muted2)' as const };
    }
    if (!prevKey || !weights[prevKey]) {
      return { text: 'No previous data', color: 'var(--muted2)' as const };
    }
    const dToday = kgToDisplay(todayEntry.value, unit);
    const dPrev = kgToDisplay(weights[prevKey].value, unit);
    const diffU = dToday - dPrev;
    const arrow = diffU >= 0 ? '▲' : '▼';
    const sign = diffU > 0 ? '+' : '';
    return {
      text: `${arrow} ${sign}${diffU.toFixed(1)} ${unit} from last entry`,
      color: diffU > 0 ? ('var(--red)' as const) : ('var(--green)' as const),
    };
  }, [todayEntry, prevKey, weights, unit]);

  const chartSeries = useMemo(() => buildWeightChartSeries(weights, startOfToday()), [weights]);

  function logWeight() {
    const val = parseFloat(wInput);
    if (!val || Number.isNaN(val)) {
      showToast('Enter a weight');
      return;
    }
    const kg = displayToKg(val, unit);
    setWeight(todayKey, kg, wNote.trim());
    setOpen(false);
    setWInput('');
    setWNote('');
    showToast(`Weight ${formatWeight(kg, unit, 1)} ${unit} logged!`);
  }

  return (
    <div className="page">
      <div className="page-header">
        <div className="page-title">Weight</div>
        <div className="page-sub">Daily tracking</div>
      </div>

      <div className="card" style={{ textAlign: 'center', padding: '28px 20px', marginBottom: 12 }}>
        <div style={{ fontSize: 13, color: 'var(--muted2)', marginBottom: 6 }}>TODAY</div>
        <div className="weight-big">{todayEntry ? formatWeight(todayEntry.value, unit, 1) : '--'}</div>
        <div style={{ color: 'var(--muted2)', fontSize: 16, marginTop: 4 }}>{unit}</div>
        <div className="weight-change" style={{ color: changeLine.color }}>
          {changeLine.text}
        </div>
        <button type="button" className="btn-primary" style={{ marginTop: 18, width: 'auto', padding: '12px 32px' }} onClick={() => setOpen(true)}>
          Log Weight
        </button>
      </div>

      <div className="chart-wrap">
        <div className="chart-title">Last 7 Days</div>
        <WeightChart series={chartSeries} unit={unit} />
        <div className="chart-labels">
          {chartSeries.map((p) => (
            <span key={p.key} className="chart-label">
              {p.label}
            </span>
          ))}
        </div>
      </div>

      <div className="section-title">History</div>
      <div className="card">
        {sortedKeys.length === 0 ? (
          <div className="empty">
            <div className="empty-icon">⚖️</div>
            <div className="empty-text">No weight logged yet</div>
          </div>
        ) : (
          [...sortedKeys]
            .reverse()
            .slice(0, 14)
            .map((k) => (
              <div key={k} className="food-item">
                <div className="food-dot" style={{ background: 'var(--blue)' }} />
                <div className="food-info">
                  <div className="food-name">
                    {parseDateKey(k).toLocaleDateString('en-US', { weekday: 'short', month: 'short', day: 'numeric' })}
                  </div>
                  {weights[k].note ? <div className="food-detail">{weights[k].note}</div> : null}
                </div>
                <div className="food-cal" style={{ color: 'var(--blue)' }}>
                  {formatWeight(weights[k].value, unit, 1)} {unit}
                </div>
                <button
                  type="button"
                  className="food-del"
                  onClick={() => {
                    deleteWeight(k);
                    showToast('Entry deleted');
                  }}
                  aria-label="Delete entry"
                >
                  ✕
                </button>
              </div>
            ))
        )}
      </div>

      <Modal id="weightModal" open={open} title="Log Weight" onClose={() => setOpen(false)}>
        <div className="input-group">
          <div className="input-label">Weight ({unit})</div>
          <input
            className="inp"
            type="number"
            step={0.1}
            value={wInput}
            onChange={(e) => setWInput(e.target.value)}
            placeholder={unit === 'kg' ? '70.5' : '155'}
          />
        </div>
        <div className="input-group">
          <div className="input-label">Note (optional)</div>
          <input className="inp" value={wNote} onChange={(e) => setWNote(e.target.value)} placeholder="e.g. Morning, before breakfast" />
        </div>
        <button type="button" className="btn-primary" onClick={logWeight}>
          Save
        </button>
        <button type="button" className="btn-sec" onClick={() => setOpen(false)}>
          Cancel
        </button>
      </Modal>
    </div>
  );
}
