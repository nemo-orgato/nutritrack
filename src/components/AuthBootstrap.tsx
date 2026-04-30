import { useEffect, useLayoutEffect } from 'react';
import { getSupabase, isSupabaseConfigured } from '../lib/supabase';
import { loadCloudIntoStore } from '../lib/cloudBootstrap';
import { useAuthStore } from '../store/authStore';
import { useNutriStore } from '../store/useNutriStore';

export function AuthBootstrap({ children }: { children: React.ReactNode }) {
  const initializing = useAuthStore((s) => s.initializing);

  useEffect(() => {
    if (!isSupabaseConfigured) {
      useAuthStore.setState({ session: null, initializing: false });
      return;
    }
    const sb = getSupabase();

    sb.auth.getSession().then(({ data }) => {
      useAuthStore.setState({ session: data.session ?? null, initializing: false });
    });

    const {
      data: { subscription },
    } = sb.auth.onAuthStateChange((_event, session) => {
      useAuthStore.setState({ session });
    });

    return () => subscription.unsubscribe();
  }, []);

  const session = useAuthStore((s) => s.session);

  useLayoutEffect(() => {
    if (!isSupabaseConfigured || initializing) return;
    if (session?.user?.id) {
      useNutriStore.setState({ remoteUserId: session.user.id });
    }
  }, [session?.user?.id, initializing]);

  useEffect(() => {
    if (!isSupabaseConfigured || initializing) return;
    if (!session?.user?.id) {
      useNutriStore.getState().resetLocalState();
      useNutriStore.setState({ remoteUserId: null });
      return;
    }
    const uid = session.user.id;
    void loadCloudIntoStore(uid).catch((err) => {
      console.error(err);
      useNutriStore.getState().showToast('Could not load cloud data');
    });
  }, [session?.user?.id, initializing]);

  return <>{children}</>;
}
