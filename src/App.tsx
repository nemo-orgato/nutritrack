import { Routes, Route } from 'react-router-dom';
import { Layout } from './components/Layout';
import { Splash } from './components/Splash';
import { ToastHost } from './components/ToastHost';
import { HomePage } from './pages/HomePage';
import { FoodsPage } from './pages/FoodsPage';
import { WeightPage } from './pages/WeightPage';
import { SettingsPage } from './pages/SettingsPage';
import { AuthPage } from './pages/AuthPage';
import { useAuthStore } from './store/authStore';
import { isSupabaseConfigured } from './lib/supabase';

export default function App() {
  const initializing = useAuthStore((s) => s.initializing);
  const session = useAuthStore((s) => s.session);

  if (initializing && isSupabaseConfigured) {
    return <Splash />;
  }

  /** No cloud setup → use the app immediately; everything stays on your phone. */
  if (isSupabaseConfigured && !session?.user) {
    return (
      <>
        <ToastHost />
        <div className="app-shell">
          <AuthPage />
        </div>
      </>
    );
  }

  return (
    <>
      <ToastHost />
      <div className="app-shell">
        <Routes>
          <Route element={<Layout />}>
            <Route path="/" element={<HomePage />} />
            <Route path="/foods" element={<FoodsPage />} />
            <Route path="/weight" element={<WeightPage />} />
            <Route path="/settings" element={<SettingsPage />} />
          </Route>
        </Routes>
      </div>
    </>
  );
}
