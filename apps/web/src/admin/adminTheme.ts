export type AdminTheme = 'light' | 'dark';

export const THEME_KEY = 'riwi_admin_theme';

/** Theme chosen in this browser, or the one of the system. */
export function initialTheme(): AdminTheme {
  try {
    const stored = localStorage.getItem(THEME_KEY);
    if (stored === 'light' || stored === 'dark') return stored;
  } catch {
    /* Without storage the system decides. */
  }
  return window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
}
