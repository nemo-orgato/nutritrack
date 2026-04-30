import { RING_CIRCUMFERENCE, ringProgress } from '../lib/domain';

type Props = {
  foodCals: number;
  goal: number;
};

export function CalorieRing({ foodCals, goal }: Props) {
  const pct = ringProgress(foodCals, goal);
  const offset = RING_CIRCUMFERENCE * (1 - pct);
  const over = goal > 0 && foodCals > goal;
  return (
    <div className="ring-wrap">
      <svg className="ring-svg" viewBox="0 0 110 110">
        <circle className="ring-bg" cx="55" cy="55" r="46" />
        <circle
          className="ring-fill"
          cx="55"
          cy="55"
          r="46"
          strokeDasharray={RING_CIRCUMFERENCE}
          strokeDashoffset={offset}
          style={{ stroke: over ? 'var(--red)' : 'var(--accent)' }}
        />
      </svg>
      <div className="ring-center">
        <div className="ring-cal">{foodCals}</div>
        <div className="ring-label">eaten</div>
      </div>
    </div>
  );
}
