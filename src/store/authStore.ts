import { create } from 'zustand';
import type { Session } from '@supabase/supabase-js';

type AuthState = {
  session: Session | null;
  initializing: boolean;
};

export const useAuthStore = create<AuthState>(() => ({
  session: null,
  initializing: true,
}));
