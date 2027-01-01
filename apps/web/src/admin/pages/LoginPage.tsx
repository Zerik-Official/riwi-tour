import { type FormEvent, useEffect, useRef, useState } from 'react';
import { Link, Navigate, useLocation } from 'react-router-dom';
import { ArrowLeft, Eye, EyeOff } from 'lucide-react';
import RiwiLogo from '../../components/RiwiLogo';
import { Skeleton, SkeletonView } from '../../components/Skeleton';
import TurnstileWidget, { type TurnstileWidgetHandle } from '../../components/TurnstileWidget';
import { useCountdown } from '../../hooks/useCountdown';
import { ApiError } from '../../services/http';
import type { AdminCopy } from '../adminCopy';
import { useAdminPreferences } from '../AdminPreferences';
import { useAdminSession } from '../AdminSession';
import PreferenceControls from '../components/PreferenceControls';
import { LoginSkeleton } from '../components/PanelSkeleton';
import { errorText } from '../errorText';
import { login } from '../services/adminApi';

const EMAIL_PATTERN = /^[^@\s]+@[^@\s]+\.[^@\s]+$/;
const DEFAULT_WAIT_SECONDS = 60;

type LoginField = 'email' | 'password';
type LoginCopy = AdminCopy['login'];
type FieldErrors = Partial<Record<LoginField, (text: LoginCopy) => string>>;

function validate(email: string, password: string): FieldErrors {
  const errors: FieldErrors = {};
  if (!email) errors.email = (text) => text.emailRequired;
  else if (!EMAIL_PATTERN.test(email)) errors.email = (text) => text.emailInvalid;
  if (!password) errors.password = (text) => text.passwordRequired;
  return errors;
}

/** Returns the page the administrator was opening. Only paths of the panel are accepted. */
function returnPath(state: unknown): string {
  const from = typeof state === 'object' && state !== null && 'from' in state ? state.from : null;
  return typeof from === 'string' && /^\/admin(?=$|[/?])/.test(from) && !from.startsWith('/admin/login') ? from : '/admin';
}

/** Login of the panel. Each Turnstile token is sent once, and the email and the password stay in memory only. */
export default function LoginPage() {
  const { session, signIn } = useAdminSession();
  const { copy, locale, theme } = useAdminPreferences();
  const text = copy.login;
  const target = returnPath(useLocation().state);

  const turnstile = useRef<TurnstileWidgetHandle>(null);
  const emailRef = useRef<HTMLInputElement>(null);
  const passwordRef = useRef<HTMLInputElement>(null);
  const [token, setToken] = useState<string | null>(null);
  const [challengeFailed, setChallengeFailed] = useState(false);
  const [visible, setVisible] = useState(false);
  const [sending, setSending] = useState(false);
  const [fieldErrors, setFieldErrors] = useState<FieldErrors>({});
  const [failure, setFailure] = useState<ApiError | null>(null);
  const [wait, startWait] = useCountdown();

  useEffect(() => {
    if (failure?.status === 401) passwordRef.current?.focus();
  }, [failure]);

  if (session.status === 'checking') return <LoginSkeleton label={copy.checking} />;
  if (session.status === 'authenticated') return <Navigate to={target} replace />;

  const failureText = () => {
    if (wait > 0) return text.rateLimited(wait);
    if (!failure || failure.status === 429) return null;
    if (failure.code === 'captcha_failed') return text.captchaFailed;
    if (failure.code === 'captcha_unavailable') return text.captchaUnavailable;
    if (failure.status === 401 || failure.status === 422) return text.invalidCredentials;
    return errorText(failure, copy);
  };

  const submit = async (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    if (!token || sending || wait > 0) return;

    const email = emailRef.current?.value.trim() ?? '';
    const password = passwordRef.current?.value ?? '';
    const errors = validate(email, password);
    setFieldErrors(errors);
    setFailure(null);
    if (errors.email || errors.password) {
      (errors.email ? emailRef : passwordRef).current?.focus();
      return;
    }

    setSending(true);
    try {
      signIn(await login({ email, password, turnstileToken: token }));
    } catch (error) {
      const problem = error instanceof ApiError ? error : new ApiError(0, 'unknown');
      setSending(false);
      setFailure(problem);
      if (problem.status === 429) startWait(problem.retryAfterSeconds ?? DEFAULT_WAIT_SECONDS);
      setToken(null);
      turnstile.current?.reset();
    }
  };

  const message = failureText();
  const notice =
    message ??
    (session.status === 'unavailable'
      ? errorText(session.error, copy)
      : session.expired
        ? text.expired
        : null);

  return (
    <div className="adm-login">
      <div className="adm-login-scene" aria-hidden="true">
        <img src="/assets/spaces/building-natural.png" alt="" />
      </div>
      <main>
        <div className="adm-login-top">
          <Link to="/" className="adm-link">
            <ArrowLeft aria-hidden="true" />
            {copy.toSite}
          </Link>
          <PreferenceControls />
        </div>
        <form onSubmit={(event) => void submit(event)} noValidate>
          <RiwiLogo variant={theme === 'dark' ? 'white' : 'ink'} size={30} />
          <h1>{text.title}</h1>
          <p>{text.text}</p>

          <div aria-live="assertive">
            {notice && <p className={`adm-notice ${message || session.status === 'unavailable' ? 'adm-notice-error' : ''}`}>{notice}</p>}
          </div>

          <fieldset disabled={sending || wait > 0}>
            <div className="adm-field">
              <label htmlFor="admin-email">{text.email}</label>
              <input
                ref={emailRef}
                id="admin-email"
                name="email"
                type="email"
                autoComplete="username"
                autoCapitalize="none"
                spellCheck={false}
                aria-invalid={Boolean(fieldErrors.email)}
                aria-describedby={fieldErrors.email && 'admin-email-error'}
              />
              {fieldErrors.email && <p id="admin-email-error" className="adm-field-error">{fieldErrors.email(text)}</p>}
            </div>
            <div className="adm-field">
              <label htmlFor="admin-password">{text.password}</label>
              <div className="adm-password">
                <input
                  ref={passwordRef}
                  id="admin-password"
                  name="password"
                  type={visible ? 'text' : 'password'}
                  autoComplete="current-password"
                  aria-invalid={Boolean(fieldErrors.password)}
                  aria-describedby={fieldErrors.password && 'admin-password-error'}
                />
                <button
                  type="button"
                  className="adm-icon-button"
                  aria-label={visible ? text.hidePassword : text.showPassword}
                  title={visible ? text.hidePassword : text.showPassword}
                  onClick={() => setVisible((current) => !current)}
                >
                  {visible ? <EyeOff aria-hidden="true" /> : <Eye aria-hidden="true" />}
                </button>
              </div>
              {fieldErrors.password && <p id="admin-password-error" className="adm-field-error">{fieldErrors.password(text)}</p>}
            </div>
          </fieldset>

          <div className="adm-challenge" role="group" aria-label={text.challengeLabel}>
            {!token && !challengeFailed && !sending && (
              <SkeletonView label={text.challengeLoading} className="adm-challenge-skeleton">
                <Skeleton width="300px" height="65px" />
              </SkeletonView>
            )}
            <TurnstileWidget
              key={`${theme}-${locale}`}
              ref={turnstile}
              action="admin_login"
              locale={locale}
              theme={theme}
              onVerify={(value) => {
                setToken(value);
                setChallengeFailed(false);
              }}
              onExpire={() => setToken(null)}
              onError={() => {
                setToken(null);
                setChallengeFailed(true);
              }}
            />
          </div>

          <button type="submit" className="adm-button adm-button-wide" disabled={!token || sending || wait > 0}>
            {sending ? text.submitting : text.submit}
          </button>
        </form>
      </main>
    </div>
  );
}
