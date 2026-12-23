import { forwardRef, useCallback, useEffect, useImperativeHandle, useRef, useState } from 'react';
import { DEFAULT_SCRIPT_ID, Turnstile, type TurnstileInstance } from '@marsidev/react-turnstile';
import { UI } from '../data/riwiContent';
import type { Locale } from '../types/analytics';

const CONFIGURED_SITE_KEY = (import.meta.env.VITE_TURNSTILE_SITE_KEY ?? '').trim();
/** Time to wait for the Cloudflare script before telling the visitor that something is blocking it. */
const LOAD_TIMEOUT_MS = 15_000;

/** Codes passed to `onError` that come from this component. Any other code comes from Cloudflare. */
export const TURNSTILE_ERROR = {
  missingSiteKey: 'missing_site_key',
  scriptFailed: 'script_failed',
  loadTimeout: 'load_timeout',
  unsupported: 'unsupported_browser',
} as const;

export interface TurnstileWidgetHandle {
  /** Discards the current token and asks for a new one. Call it after every submit: a token is valid once. */
  reset: () => void;
}

interface TurnstileWidgetProps {
  /** Name of the protected action, for example `admin_login`. The backend checks it. */
  action: string;
  locale: Locale;
  /** Receives a token that only the backend can validate. */
  onVerify: (token: string) => void;
  /** The token is no longer valid. The widget asks for another one on its own. */
  onExpire?: () => void;
  /** There is no valid token. Receives a `TURNSTILE_ERROR` or a Cloudflare error code. */
  onError?: (code: string) => void;
  theme?: 'light' | 'dark';
  /** Overrides `VITE_TURNSTILE_SITE_KEY`. Only the test page needs it. */
  siteKey?: string;
}

/** Cloudflare Turnstile challenge. The Cloudflare script is downloaded only when this component is rendered. */
const TurnstileWidget = forwardRef<TurnstileWidgetHandle, TurnstileWidgetProps>(function TurnstileWidget(
  { action, locale, onVerify, onExpire, onError, theme = 'light', siteKey = CONFIGURED_SITE_KEY },
  ref,
) {
  const t = UI[locale];
  const widgetRef = useRef<TurnstileInstance>(null);
  const onErrorRef = useRef(onError);
  const [errorCode, setErrorCode] = useState<string | null>(null);
  const [loaded, setLoaded] = useState(false);
  const [attempt, setAttempt] = useState(0);

  useEffect(() => {
    onErrorRef.current = onError;
  });

  const fail = useCallback((code: string) => {
    setErrorCode(code);
    onErrorRef.current?.(code);
  }, []);

  useEffect(() => {
    if (siteKey) return;
    console.error('[Turnstile] VITE_TURNSTILE_SITE_KEY is not set, so the challenge cannot be shown.');
    fail(TURNSTILE_ERROR.missingSiteKey);
  }, [siteKey, fail]);

  useEffect(() => {
    if (!siteKey || loaded) return;
    const timer = window.setTimeout(() => fail(TURNSTILE_ERROR.loadTimeout), LOAD_TIMEOUT_MS);
    return () => window.clearTimeout(timer);
  }, [siteKey, loaded, attempt, fail]);

  const reset = useCallback(() => {
    if (!siteKey) return;
    setErrorCode(null);
    if (loaded) {
      widgetRef.current?.reset();
      return;
    }
    // The library never retries a script that failed, so remove the tag and mount the widget again.
    if (!window.turnstile) document.getElementById(DEFAULT_SCRIPT_ID)?.remove();
    setAttempt((current) => current + 1);
  }, [siteKey, loaded]);

  useImperativeHandle(ref, () => ({ reset }), [reset]);

  const dark = theme === 'dark';
  const message = !errorCode
    ? null
    : errorCode === TURNSTILE_ERROR.missingSiteKey
      ? t.turnstileUnavailable
      : errorCode === TURNSTILE_ERROR.scriptFailed || errorCode === TURNSTILE_ERROR.loadTimeout
        ? t.turnstileBlocked
        : errorCode === TURNSTILE_ERROR.unsupported
          ? t.turnstileUnsupported
          : t.turnstileFailed;

  return (
    <div>
      {siteKey && (
        <Turnstile
          key={attempt}
          ref={widgetRef}
          siteKey={siteKey}
          options={{ action, language: locale, theme, size: 'flexible' }}
          scriptOptions={{ onError: () => fail(TURNSTILE_ERROR.scriptFailed) }}
          onWidgetLoad={() => {
            setLoaded(true);
            setErrorCode(null);
          }}
          onSuccess={(token) => {
            setErrorCode(null);
            onVerify(token);
          }}
          onExpire={() => onExpire?.()}
          onError={fail}
          onUnsupported={() => fail(TURNSTILE_ERROR.unsupported)}
        />
      )}
      {message && (
        <div
          role="alert"
          className={`mt-2 rounded-xl border px-3 py-2 text-sm leading-relaxed ${
            dark ? 'border-white/25 bg-white/5 text-white' : 'border-[#e2e3e7] bg-[#f8f9fa] text-[#1d2125]'
          }`}
        >
          <p>{message}</p>
          {import.meta.env.DEV && <p className="mt-1 font-mono text-xs">Turnstile: {errorCode}</p>}
          {siteKey && errorCode !== TURNSTILE_ERROR.unsupported && (
            <button type="button" onClick={reset} className="mt-1 min-h-[44px] font-bold underline underline-offset-2">
              {t.turnstileRetry}
            </button>
          )}
        </div>
      )}
    </div>
  );
});

export default TurnstileWidget;
