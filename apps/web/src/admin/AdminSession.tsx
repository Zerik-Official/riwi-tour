import { createContext, useCallback, useContext, useEffect, useMemo, useState, type ReactNode } from 'react';
import { ApiError } from '../services/http';
import { type AdminUser, fetchCurrentUser, logout, onSessionExpired } from './services/adminApi';

/** State of the session. `unavailable` means the backend could not confirm whether there is one. */
export type SessionState =
  | { status: 'checking' }
  | { status: 'anonymous'; expired: boolean }
  | { status: 'unavailable'; error: ApiError }
  | { status: 'authenticated'; user: AdminUser };

interface AdminSessionValue {
  session: SessionState;
  /** Asks the backend again whether there is a session. */
  check: () => void;
  signIn: (user: AdminUser) => void;
  /** Ends the session. Rejects, and keeps it open, when the backend does not confirm it. */
  signOut: () => Promise<void>;
}

const AdminSessionContext = createContext<AdminSessionValue | null>(null);

/** Keeps the session of the panel. Nothing about it is stored in the browser besides the cookie of the backend. */
export function AdminSessionProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<SessionState>({ status: 'checking' });

  const check = useCallback(() => {
    setSession({ status: 'checking' });
    fetchCurrentUser().then(
      (user) => setSession({ status: 'authenticated', user }),
      (error: unknown) => {
        const failure = error instanceof ApiError ? error : new ApiError(0, 'unknown');
        setSession(
          failure.status === 401
            ? { status: 'anonymous', expired: false }
            : { status: 'unavailable', error: failure },
        );
      },
    );
  }, []);

  useEffect(check, [check]);

  useEffect(() => {
    onSessionExpired(() => setSession({ status: 'anonymous', expired: true }));
    return () => onSessionExpired(null);
  }, []);

  const signIn = useCallback((user: AdminUser) => setSession({ status: 'authenticated', user }), []);

  const signOut = useCallback(async () => {
    try {
      await logout();
    } catch (error) {
      if (!(error instanceof ApiError) || error.status !== 401) throw error;
    }
    setSession({ status: 'anonymous', expired: false });
  }, []);

  const value = useMemo(() => ({ session, check, signIn, signOut }), [session, check, signIn, signOut]);
  return <AdminSessionContext.Provider value={value}>{children}</AdminSessionContext.Provider>;
}

/** Session of the panel. It only works inside {@link AdminSessionProvider}. */
export function useAdminSession(): AdminSessionValue {
  const value = useContext(AdminSessionContext);
  if (!value) throw new Error('useAdminSession needs AdminSessionProvider');
  return value;
}
