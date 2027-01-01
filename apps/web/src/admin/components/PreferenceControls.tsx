import { Moon, Sun } from 'lucide-react';
import { useAdminPreferences } from '../AdminPreferences';

/** Language and theme switches of the panel and its login page. */
export default function PreferenceControls() {
  const { locale, setLocale, theme, setTheme, copy } = useAdminPreferences();
  const label = theme === 'dark' ? copy.useLight : copy.useDark;
  const Icon = theme === 'dark' ? Sun : Moon;

  return (
    <div className="adm-preferences">
      <div className="adm-segmented" role="group" aria-label={copy.language}>
        {(['es', 'en'] as const).map((code) => (
          <button key={code} type="button" aria-pressed={locale === code} onClick={() => setLocale(code)}>
            {code.toUpperCase()}
          </button>
        ))}
      </div>
      <button
        type="button"
        className="adm-icon-button"
        aria-label={label}
        title={label}
        onClick={() => setTheme(theme === 'dark' ? 'light' : 'dark')}
      >
        <Icon aria-hidden="true" />
      </button>
    </div>
  );
}
