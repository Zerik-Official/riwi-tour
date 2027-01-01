import { ApiError, request, requestRaw } from '../../services/http';

/** Roles of the panel. `analyst` only sees aggregated metrics. */
export type AdminRole = 'admin' | 'analyst';

/** Administrator of the active session. */
export interface AdminUser {
  email: string;
  name?: string;
  role: AdminRole;
}

/** Body of `POST /admin/auth/login`. */
export interface LoginCredentials {
  email: string;
  password: string;
  turnstileToken: string;
}

type Options = Omit<NonNullable<Parameters<typeof request>[1]>, 'withSession'>;

let notifyExpired: (() => void) | null = null;

/** Registers the callback that runs when the backend no longer accepts the session. */
export function onSessionExpired(callback: (() => void) | null): void {
  notifyExpired = callback;
}

async function guarded<T>(send: () => Promise<T>): Promise<T> {
  try {
    return await send();
  } catch (error) {
    if (error instanceof ApiError && error.status === 401) notifyExpired?.();
    throw error;
  }
}

/** Sends an authenticated request. A `401` ends the session of the panel. */
export function adminRequest<T>(path: string, options: Options = {}): Promise<T> {
  return guarded(() => request<T>(path, { ...options, withSession: true }));
}

/** Like {@link adminRequest}, for answers that are files. */
export function adminDownload(path: string): Promise<Response> {
  return guarded(() => requestRaw(path, { withSession: true }));
}

/** Returns the administrator of the current session. Rejects with a `401` when there is none. */
export function fetchCurrentUser(): Promise<AdminUser> {
  return request<AdminUser>('/admin/auth/me', { withSession: true });
}

/** Starts a session. The backend keeps it in an `HttpOnly` cookie. */
export function login({ email, password, turnstileToken }: LoginCredentials): Promise<AdminUser> {
  return request<AdminUser>('/admin/auth/login', {
    method: 'POST',
    json: { email, password, turnstile_token: turnstileToken },
    withSession: true,
  });
}

/** Ends the session in the backend. */
export function logout(): Promise<void> {
  return request<void>('/admin/auth/logout', { method: 'POST', withSession: true });
}
