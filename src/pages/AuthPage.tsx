import { useState } from 'react';
import { getSupabase, isSupabaseConfigured } from '../lib/supabase';
import { useNutriStore } from '../store/useNutriStore';

export function AuthPage() {
  const showToast = useNutriStore((s) => s.showToast);
  const [mode, setMode] = useState<'signin' | 'signup'>('signin');
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [busy, setBusy] = useState(false);

  if (!isSupabaseConfigured) {
    return (
      <div className="page" style={{ paddingTop: 48 }}>
        <div className="page-title">Configuration required</div>
        <p style={{ color: 'var(--muted2)', marginTop: 12, fontSize: 14, lineHeight: 1.6 }}>
          Add <code style={{ color: 'var(--accent)' }}>VITE_SUPABASE_URL</code> and{' '}
          <code style={{ color: 'var(--accent)' }}>VITE_SUPABASE_ANON_KEY</code> to your environment, then rebuild.
        </p>
      </div>
    );
  }

  async function submit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    const em = email.trim();
    const pw = password;
    if (!em || !pw) {
      showToast('Enter email and password');
      return;
    }
    setBusy(true);
    try {
      const sb = getSupabase();
      if (mode === 'signup') {
        const { error } = await sb.auth.signUp({ email: em, password: pw });
        if (error) throw error;
        showToast('Check your email to confirm, then sign in.');
        setMode('signin');
      } else {
        const { error } = await sb.auth.signInWithPassword({ email: em, password: pw });
        if (error) throw error;
      }
    } catch (err: unknown) {
      const msg = err instanceof Error ? err.message : 'Auth failed';
      showToast(msg);
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="page" style={{ paddingTop: 32, maxWidth: 360, margin: '0 auto' }}>
      <div className="page-header">
        <div className="page-title">NutriTrack</div>
        <div className="page-sub">{mode === 'signin' ? 'Sign in to sync your data' : 'Create an account'}</div>
      </div>

      <form onSubmit={submit} className="card" style={{ marginTop: 8 }}>
        <div className="input-group">
          <div className="input-label">Email</div>
          <input
            className="inp"
            type="email"
            autoComplete="email"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            placeholder="you@example.com"
          />
        </div>
        <div className="input-group">
          <div className="input-label">Password</div>
          <input
            className="inp"
            type="password"
            autoComplete={mode === 'signin' ? 'current-password' : 'new-password'}
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            placeholder="••••••••"
          />
        </div>
        <button type="submit" className="btn-primary" disabled={busy}>
          {busy ? 'Please wait…' : mode === 'signin' ? 'Sign in' : 'Sign up'}
        </button>
        <button
          type="button"
          className="btn-sec"
          onClick={() => setMode(mode === 'signin' ? 'signup' : 'signin')}
        >
          {mode === 'signin' ? 'Need an account? Sign up' : 'Have an account? Sign in'}
        </button>
      </form>

      <p style={{ color: 'var(--muted)', fontSize: 12, marginTop: 24, textAlign: 'center', lineHeight: 1.5 }}>
        Data is stored in PostgreSQL (Supabase) and tied to your account. Use the same login on web and iOS.
      </p>
    </div>
  );
}
