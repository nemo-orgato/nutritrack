import { NavLink } from 'react-router-dom';

function HomeIcon() {
  return (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
      <path d="M3 9l9-7 9 7v11a2 2 0 01-2 2H5a2 2 0 01-2-2z" />
      <polyline points="9 22 9 12 15 12 15 22" />
    </svg>
  );
}

function PlusIcon() {
  return (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
      <path d="M12 5v14M5 12h14" />
    </svg>
  );
}

function WeightIcon() {
  return (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
      <circle cx="12" cy="12" r="10" />
      <path d="M12 8v4l3 3" />
    </svg>
  );
}

function SettingsIcon() {
  return (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
      <circle cx="12" cy="12" r="3" />
      <path d="M19.07 4.93a10 10 0 010 14.14M4.93 4.93a10 10 0 000 14.14" />
    </svg>
  );
}

export function BottomNav() {
  return (
    <nav className="bottom-nav">
      <NavLink to="/" end className={({ isActive }) => 'nav-btn' + (isActive ? ' active' : '')}>
        <HomeIcon />
        Home
      </NavLink>
      <NavLink to="/foods" className={({ isActive }) => 'nav-btn' + (isActive ? ' active' : '')}>
        <PlusIcon />
        Foods
      </NavLink>
      <NavLink to="/weight" className={({ isActive }) => 'nav-btn' + (isActive ? ' active' : '')}>
        <WeightIcon />
        Weight
      </NavLink>
      <NavLink to="/settings" className={({ isActive }) => 'nav-btn' + (isActive ? ' active' : '')}>
        <SettingsIcon />
        Settings
      </NavLink>
    </nav>
  );
}
