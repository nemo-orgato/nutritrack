import { kgToDisplay } from '../lib/weightConvert';

type Point = { label: string; value: number | null };

type Props = {
  series: Point[];
  unit: 'kg' | 'lbs';
};

export function WeightChart({ series, unit }: Props) {
  const displayVals = series.map((p) => (p.value == null ? null : kgToDisplay(p.value, unit))).filter((v): v is number => v != null);
  if (displayVals.length < 2) {
    return (
      <svg className="chart-svg" viewBox="0 0 340 80" preserveAspectRatio="none">
        <text x="50%" y="50%" textAnchor="middle" fill="#64748b" fontSize="12" fontFamily="Sora, sans-serif">
          Log weight to see chart
        </text>
      </svg>
    );
  }
  const min = Math.min(...displayVals) - 1;
  const max = Math.max(...displayVals) + 1;
  const pts = series.map((p, i) => {
    const x = 10 + i * (320 / 6);
    const disp = p.value == null ? null : kgToDisplay(p.value, unit);
    const y =
      disp == null ? null : 70 - ((disp - min) / (max - min)) * 60;
    return { x, y, v: disp };
  });
  const pathPts = pts.filter((p): p is { x: number; y: number; v: number } => p.y !== null);
  const path = pathPts.map((p, i) => (i === 0 ? `M${p.x},${p.y}` : `L${p.x},${p.y}`)).join(' ');
  return (
    <svg className="chart-svg" viewBox="0 0 340 80" preserveAspectRatio="none">
      <defs>
        <linearGradient id="wg" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor="#f97316" stopOpacity="0.3" />
          <stop offset="100%" stopColor="#f97316" stopOpacity="0" />
        </linearGradient>
      </defs>
      <path
        d={`${path} L${pathPts[pathPts.length - 1].x},80 L${pathPts[0].x},80 Z`}
        fill="url(#wg)"
      />
      <path
        d={path}
        fill="none"
        stroke="#f97316"
        strokeWidth="2.5"
        strokeLinecap="round"
        strokeLinejoin="round"
      />
      {pathPts.map((p) => (
        <circle key={p.x} cx={p.x} cy={p.y} r="4" fill="#f97316" />
      ))}
    </svg>
  );
}
