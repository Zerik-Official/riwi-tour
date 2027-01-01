import { type FormEvent, useEffect, useId, useLayoutEffect, useRef, useState } from 'react';
import { X } from 'lucide-react';
import { OFFICIAL } from '../../data/riwiContent';
import { useCountdown } from '../../hooks/useCountdown';
import { ApiError } from '../../services/http';
import { CAMPUSES, DOCUMENT_TYPES, submitRegistration, TERMS_VERSION } from '../../services/registrationApi';
import { sendWebEvent } from '../../services/webEvents';
import type { Locale } from '../../types/analytics';
import { INTEREST_COPY } from './interestCopy';
import {
  EMPTY_VALUES,
  type ErrorCode,
  FORM_FIELDS,
  type FormErrors,
  type FormField,
  latestBirthDate,
  normalize,
  PHONE_PREFIX,
  toRegistration,
  validate,
} from './interestForm';
import { PRIVACY_NOTICE } from './privacyNotice';
import './interest-form.css';

const DEFAULT_WAIT_SECONDS = 30;
const SELECT_OPTIONS = { document_type: DOCUMENT_TYPES, campus_interest: CAMPUSES } as const;

/** Attributes that help the browser to fill and to show the right keyboard for each input. */
const INPUT_ATTRIBUTES: Partial<Record<FormField, React.InputHTMLAttributes<HTMLInputElement>>> = {
  first_name: { autoComplete: 'given-name', maxLength: 80 },
  last_name: { autoComplete: 'family-name', maxLength: 80 },
  document_number: { autoComplete: 'off', maxLength: 30 },
  birth_date: { type: 'date', autoComplete: 'bday', min: '1900-01-01' },
  email: { type: 'email', autoComplete: 'email', maxLength: 254 },
  phone: { type: 'tel', autoComplete: 'tel-national', inputMode: 'tel', maxLength: 20 },
};

type Failure = 'network' | 'rateLimited' | 'unavailable' | 'fields';
type Status = 'editing' | 'sending' | 'sent';

function isFormField(field: string): field is FormField {
  return (FORM_FIELDS as readonly string[]).includes(field);
}

function failureOf(error: ApiError): Failure {
  if (error.status === 0) return 'network';
  if (error.status === 422) return 'fields';
  return error.status === 429 ? 'rateLimited' : 'unavailable';
}

/**
 * Form for future coders, next to the privacy notice it asks to accept. The data lives in memory only and goes only
 * to `POST /registrations`. The answer never tells whether the person was already registered.
 */
export default function InterestFormDialog({ locale, onClose }: { locale: Locale; onClose: () => void }) {
  const text = INTEREST_COPY[locale];
  const notice = PRIVACY_NOTICE[locale];
  const id = useId();
  const dialog = useRef<HTMLDialogElement>(null);
  const successTitle = useRef<HTMLHeadingElement>(null);

  const [values, setValues] = useState(EMPTY_VALUES);
  const [errors, setErrors] = useState<FormErrors>({});
  const [accepted, setAccepted] = useState(false);
  const [outdated, setOutdated] = useState(false);
  const [status, setStatus] = useState<Status>('editing');
  const [failure, setFailure] = useState<Failure | null>(null);
  const [wait, startWait] = useCountdown();
  const sending = status === 'sending';

  useLayoutEffect(() => {
    const element = dialog.current;
    if (!element?.open) element?.showModal();
    return () => element?.close();
  }, []);

  useEffect(() => {
    sendWebEvent('interest_form_opened', {});
  }, []);

  useEffect(() => {
    if (status === 'sent') successTitle.current?.focus();
    if (status !== 'editing') return;
    const first = FORM_FIELDS.find((field) => errors[field]);
    const selector = first ? `[name="${first}"]` : '.interest-alert';
    dialog.current?.querySelector<HTMLElement>(selector)?.focus();
  }, [status, errors]);

  const reject = (found: FormErrors, codes: string[]) => {
    setErrors(found);
    sendWebEvent('interest_form_failed', { error_codes: [...new Set(codes)] });
  };

  const showFailure = (error: unknown) => {
    const problem = error instanceof ApiError ? error : new ApiError(500, 'unknown');
    const fields = problem.fields.filter(({ field }) => isFormField(field));
    const termsRejected = problem.fields.some(({ field }) => field === 'terms_version');
    setOutdated(termsRejected);
    if (termsRejected) setAccepted(false);
    if (problem.status === 429) startWait(problem.retryAfterSeconds ?? DEFAULT_WAIT_SECONDS);
    setFailure(termsRejected && fields.length === 0 ? null : failureOf(problem));
    reject(
      Object.fromEntries(fields.map(({ field, code }) => [field, code as ErrorCode])),
      problem.fields.length > 0 ? problem.fields.map(({ code }) => code) : [problem.code],
    );
  };

  const submit = async (event: FormEvent) => {
    event.preventDefault();
    if (!accepted || sending || wait > 0) return;
    const clean = normalize(values);
    const found = validate(clean);
    setValues(clean);
    setFailure(null);
    if (Object.keys(found).length > 0) {
      reject(found, Object.values(found));
      return;
    }
    setErrors({});
    setStatus('sending');
    try {
      await submitRegistration(toRegistration(clean));
      sendWebEvent('consent_accepted', { terms_version: TERMS_VERSION });
      sendWebEvent('interest_form_submitted', { campus_interest: clean.campus_interest });
      setValues(EMPTY_VALUES);
      setStatus('sent');
    } catch (error) {
      setStatus('editing');
      showFailure(error);
    }
  };

  const errorText = (field: FormField): string | null => {
    const code = errors[field];
    if (!code) return null;
    const messages = text.errors[code] ?? text.errors.invalid_format;
    return messages[field] ?? messages.other;
  };

  const renderField = (field: FormField) => {
    const error = errorText(field);
    const hint = text.hints[field];
    const description = [hint && `${id}-${field}-hint`, error && `${id}-${field}-error`].filter(Boolean).join(' ');
    const common = {
      id: `${id}-${field}`,
      name: field,
      value: values[field],
      required: true,
      'aria-invalid': Boolean(error),
      'aria-describedby': description || undefined,
      onChange: (event: { target: { value: string } }) => setValues({ ...values, [field]: event.target.value }),
    };
    const labels: Record<string, string> = field === 'document_type' ? text.documents : text.campuses;
    return (
      <div key={field} className="interest-field" data-field={field}>
        <label htmlFor={common.id}>{text.fields[field]}</label>
        {field === 'document_type' || field === 'campus_interest' ? (
          <select {...common}>
            <option value="" disabled>{text.choose}</option>
            {SELECT_OPTIONS[field].map((option) => <option key={option} value={option}>{labels[option]}</option>)}
          </select>
        ) : (
          <div className="interest-input">
            {field === 'phone' && <span aria-hidden="true">{PHONE_PREFIX}</span>}
            <input {...common} {...INPUT_ATTRIBUTES[field]} max={field === 'birth_date' ? latestBirthDate() : undefined} />
          </div>
        )}
        {hint && <p id={`${id}-${field}-hint`} className="interest-hint">{hint}</p>}
        {error && <p id={`${id}-${field}-error`} className="interest-error">{error}</p>}
      </div>
    );
  };

  const submitLabel = () => {
    if (sending) return text.submitting;
    if (wait > 0) return text.retryIn(wait);
    return failure && failure !== 'fields' ? text.retry : text.submit;
  };

  return (
    <dialog
      ref={dialog}
      className="interest-dialog"
      data-status={status}
      aria-labelledby={`${id}-title`}
      onCancel={(event) => {
        event.preventDefault();
        if (!sending) onClose();
      }}
    >
      <button type="button" className="interest-close" aria-label={text.close} disabled={sending} onClick={onClose}>
        <X aria-hidden="true" />
      </button>

      {status === 'sent' ? (
        <div className="interest-success">
          <img src="/assets/figma/riwi-fox-astronaut.png" alt="" width={200} height={200} />
          <h2 id={`${id}-title`} ref={successTitle} tabIndex={-1}>{text.successTitle}</h2>
          <p>{text.successText}</p>
          <button type="button" className="interest-submit" onClick={onClose}>{text.successClose}</button>
        </div>
      ) : (
        <form noValidate onSubmit={(event) => void submit(event)}>
          <div className="interest-main">
            <h2 id={`${id}-title`}>{text.title}</h2>
            <p className="interest-intro">{text.intro}</p>
            <fieldset disabled={sending} className="interest-fields" aria-labelledby={`${id}-title`}>
              {FORM_FIELDS.map(renderField)}
            </fieldset>
          </div>

          <div className="interest-legal">
            <h3 id={`${id}-notice`}>{notice.title}</h3>
            <div className="interest-notice" role="region" aria-labelledby={`${id}-notice`} tabIndex={0}>
              <p>{notice.version} {TERMS_VERSION}</p>
              {notice.sections.map(({ title, text: body }) => (
                <p key={title}><strong>{title}.</strong> {body}</p>
              ))}
              <p>
                {notice.policy.before}
                <a href={OFFICIAL.dataPolicyUrl} target="_blank" rel="noopener noreferrer">{notice.policy.link}</a>
                {notice.policy.after}
              </p>
            </div>
            <label className="interest-consent">
              <input
                type="checkbox"
                checked={accepted}
                disabled={sending || outdated}
                aria-describedby={outdated ? `${id}-outdated` : undefined}
                onChange={(event) => setAccepted(event.target.checked)}
              />
              <span>{text.consent}</span>
            </label>
            {outdated && <p id={`${id}-outdated`} role="alert" tabIndex={-1} className="interest-alert">{text.outdatedNotice}</p>}
            {failure && <p role="alert" tabIndex={-1} className="interest-alert">{text.failures[failure]}</p>}
            <button
              type="submit"
              className="interest-submit"
              disabled={!accepted || sending || wait > 0}
              title={accepted ? undefined : text.consentRequired}
            >
              {submitLabel()}
            </button>
            <p className="interest-hint">{text.notApplication}</p>
          </div>
        </form>
      )}
    </dialog>
  );
}
