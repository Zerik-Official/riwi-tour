import { useRef, useState } from 'react';
import TurnstileWidget, { type TurnstileWidgetHandle } from '../components/TurnstileWidget';
import type { Locale } from '../types/analytics';

/** Public test keys of Cloudflare: https://developers.cloudflare.com/turnstile/troubleshooting/testing/ */
const TEST_KEYS: { label: string; siteKey: string | undefined }[] = [
  { label: 'Always passes', siteKey: '1x00000000000000000000AA' },
  { label: 'Always fails', siteKey: '2x00000000000000000000AB' },
  { label: 'Forces an interactive challenge', siteKey: '3x00000000000000000000FF' },
  { label: 'Missing key', siteKey: '' },
  { label: 'VITE_TURNSTILE_SITE_KEY', siteKey: undefined },
];

/** Manual test bench of TurnstileWidget. Its route only exists in development. */
export default function TurnstileTestPage() {
  const widgetRef = useRef<TurnstileWidgetHandle>(null);
  const [keyIndex, setKeyIndex] = useState(0);
  const [locale, setLocale] = useState<Locale>('es');
  const [theme, setTheme] = useState<'light' | 'dark'>('light');
  const [events, setEvents] = useState<string[]>([]);
  const log = (event: string) => setEvents((current) => [...current, event].slice(-20));
  const field = 'mt-1 block min-h-[44px] w-full rounded-lg border border-[#e2e3e7] bg-white px-3 text-[#1d2125]';

  return (
    <main className={`min-h-screen p-4 font-sans ${theme === 'dark' ? 'bg-[#1d2125] text-white' : 'bg-white text-[#1d2125]'}`}>
      <div className="mx-auto grid max-w-md gap-4">
        <h1 className="text-xl font-bold">Turnstile test page</h1>
        <label>
          Site key
          <select className={field} value={keyIndex} onChange={(event) => setKeyIndex(Number(event.target.value))}>
            {TEST_KEYS.map(({ label }, index) => (
              <option key={label} value={index}>{label}</option>
            ))}
          </select>
        </label>
        <label>
          Language
          <select className={field} value={locale} onChange={(event) => setLocale(event.target.value as Locale)}>
            <option value="es">es</option>
            <option value="en">en</option>
          </select>
        </label>
        <label>
          Theme
          <select className={field} value={theme} onChange={(event) => setTheme(event.target.value as 'light' | 'dark')}>
            <option value="light">light</option>
            <option value="dark">dark</option>
          </select>
        </label>
        <TurnstileWidget
          key={keyIndex}
          ref={widgetRef}
          action="test_page"
          locale={locale}
          theme={theme}
          siteKey={TEST_KEYS[keyIndex].siteKey}
          onVerify={(token) => log(`onVerify ${token}`)}
          onExpire={() => log('onExpire')}
          onError={(code) => log(`onError ${code}`)}
        />
        <button
          type="button"
          className="min-h-[44px] rounded-xl bg-[#6b5cff] px-4 font-bold text-white"
          onClick={() => {
            log('reset');
            widgetRef.current?.reset();
          }}
        >
          Reset
        </button>
        <ol aria-label="Events" className="break-all font-mono text-xs">
          {events.map((event, index) => (
            <li key={index}>{event}</li>
          ))}
        </ol>
      </div>
    </main>
  );
}
