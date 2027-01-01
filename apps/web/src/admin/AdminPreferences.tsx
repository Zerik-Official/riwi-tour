import { createContext, useContext, useEffect, useMemo, useState, type ReactNode } from 'react';
import type { Locale } from '../types/analytics';
import { ADMIN_COPY, type AdminCopy } from './adminCopy';

export type AdminTheme = 'light' | 'dark';

interface AdminPreferencesValue {
  locale: Locale;
  setLocale: (locale: Locale) => void;
  theme: AdminTheme;
  setTheme: (theme: AdminTheme) => void;
  /** Texts of the panel in the current language. */
  copy: AdminCopy;
}

const LOCALE_KEY = 'riwi_admin_locale';
const THEME_KEY = 'riwi_admin_theme';

const AdminPreferencesContext = createContext<AdminPreferencesValue | null>(null);

function read(key: string): string | null {
  try {
    return localStorage.getItem(key);
  } catch {
    return null;
  }
}

function write(key: string, value: string): void {
  try {
    localStorage.setItem(key, value);
  } catch {
    /* Without storage the preference only lasts until the page is closed. */
  }
}

function initialTheme(): AdminTheme {
  const stored = read(THEME_KEY);
  if (stored === 'light' || stored === 'dark') return stored;
  return window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
}

/** Language and theme of the panel, remembered in this browser. */
export function AdminPreferencesProvider({ children }: { children: ReactNode }) {
  const [locale, setLocale] = useState<Locale>(() => (read(LOCALE_KEY) === 'en' ? 'en' : 'es'));
  const [theme, setTheme] = useState<AdminTheme>(initialTheme);

  useEffect(() => {
    document.documentElement.lang = locale;
    write(LOCALE_KEY, locale);
  }, [locale]);

  useEffect(() => write(THEME_KEY, theme), [theme]);

  const value = useMemo(
    () => ({ locale, setLocale, theme, setTheme, copy: ADMIN_COPY[locale] }),
    [locale, theme],
  );

  return (
    <AdminPreferencesContext.Provider value={value}>
      <div className="adm" data-theme={theme}>
        {children}
      </div>
    </AdminPreferencesContext.Provider>
  );
}

/** Language, theme and texts of the panel. It only works inside {@link AdminPreferencesProvider}. */
export function useAdminPreferences(): AdminPreferencesValue {
  const value = useContext(AdminPreferencesContext);
  if (!value) throw new Error('useAdminPreferences needs AdminPreferencesProvider');
  return value;
}
