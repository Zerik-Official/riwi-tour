import { useEffect, useRef } from 'react';
import { ShieldCheck, X } from 'lucide-react';
import QualitySelector from './QualitySelector';
import RiwiLogo from './RiwiLogo';
import { OFFICIAL, UI } from '../data/riwiContent';
import { useGraphicsQuality } from '../hooks/useGraphicsQuality';
import type { AnalyticsConsent } from '../services/analyticsConsent';
import type { Locale } from '../types/analytics';

interface ConsentModalProps {
  open: boolean;
  /** `start` asks before entering the experience. `manage` only changes the decision. */
  mode: 'start' | 'manage';
  /** Current decision, or `null` when the visitor has not decided yet. */
  consent: AnalyticsConsent | null;
  locale: Locale;
  onClose: () => void;
  onDecide: (consent: AnalyticsConsent) => void;
}

/**
 * Asks for the usage analytics permission, which is required to enter the 3D experience. The visitor can
 * withdraw it later in `manage` mode. The personal data of the interest form needs its own consent.
 * Before entering, it also lets the visitor choose the graphics quality the game starts with.
 */
export default function ConsentModal({ open, mode, consent, locale, onClose, onDecide }: ConsentModalProps) {
  const { quality, setQuality, reload } = useGraphicsQuality();
  const panelRef = useRef<HTMLDivElement>(null);
  const t = UI[locale];

  useEffect(() => {
    if (!open) return;
    panelRef.current?.focus();
    reload();
  }, [open, reload]);

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKey);
    document.body.style.overflow = 'hidden';
    return () => {
      window.removeEventListener('keydown', onKey);
      document.body.style.overflow = '';
    };
  }, [open, onClose]);

  if (!open) return null;

  const choices: { decision: AnalyticsConsent; label: string }[] =
    mode === 'start'
      ? [{ decision: 'granted', label: t.consentAcceptEnter }]
      : [
          { decision: 'denied', label: t.consentReject },
          { decision: 'granted', label: t.consentAccept },
        ];

  return (
    <div
      className="fixed inset-0 z-[70] flex items-end justify-center bg-[#171e4a]/60 backdrop-blur-sm sm:items-center sm:p-4"
      style={{ height: '100dvh' }}
      role="dialog"
      aria-modal="true"
      aria-labelledby="consent-title"
      onClick={onClose}
    >
      <div
        ref={panelRef}
        tabIndex={-1}
        className="animate-fade-up max-h-[92dvh] w-full max-w-lg overflow-y-auto outline-none rounded-t-[20px] border border-white/40 bg-white p-6 shadow-[0_24px_70px_rgba(23,30,74,0.35)] sm:rounded-[20px] sm:p-7"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="mb-5 flex">
          <RiwiLogo size={30} />
        </div>

        <div className="mb-4 flex items-start justify-between gap-4">
          <div className="flex items-center gap-3">
            <span className="flex h-11 w-11 shrink-0 items-center justify-center rounded-[10px] bg-[#e1deff] text-[#6b5cff]">
              <ShieldCheck className="h-6 w-6" />
            </span>
            <div>
              <p className="text-[9px] font-extrabold tracking-[1.8px] text-[#6b5cff]">{locale === 'es' ? 'LEY 1581 DE 2012' : 'LAW 1581 OF 2012'}</p>
              <h2 id="consent-title" className="text-lg font-bold leading-tight text-[#1d2125]">
                {mode === 'start' ? t.consentTitle : t.consentManageTitle}
              </h2>
            </div>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label={locale === 'es' ? 'Cerrar' : 'Close'}
            className="flex min-h-[44px] min-w-[44px] items-center justify-center rounded-full text-[#697077] transition hover:bg-[#f8f9fa] hover:text-[#1d2125]"
          >
            <X className="h-5 w-5" />
          </button>
        </div>

        <p className="text-sm leading-relaxed text-[#697077]">{t.consentIntro}</p>

        <ul className="mt-4 space-y-2">
          {t.consentBullets.map((b) => (
            <li key={b} className="flex gap-2.5 text-sm text-[#1d2125]/85">
              <span className="mt-[7px] h-1.5 w-1.5 shrink-0 rounded-full bg-[#6b5cff]" />
              {b}
            </li>
          ))}
        </ul>

        {mode === 'manage' && consent && (
          <p className="mt-4 rounded-2xl border border-[#e2e3e7] bg-[#f8f9fa] px-4 py-3 text-sm text-[#1d2125]/90">
            {consent === 'granted' ? t.consentStatusGranted : t.consentStatusDenied}
          </p>
        )}

        {mode === 'start' && (
          <div className="mt-5">
            <QualitySelector value={quality} onChange={setQuality} locale={locale} />
          </div>
        )}

        <div className={`mt-5 grid gap-2.5 ${mode === 'manage' ? 'sm:grid-cols-2' : ''}`}>
          {choices.map(({ decision, label }) => (
            <button
              key={decision}
              type="button"
              onClick={() => onDecide(decision)}
              className="min-h-[52px] rounded-full bg-[#6b5cff] px-4 text-[14px] font-bold text-white transition hover:bg-[#5849eb] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#6b5cff]"
            >
              {label}
            </button>
          ))}
        </div>
        <button
          type="button"
          onClick={onClose}
          className="mt-1 min-h-[44px] w-full rounded-full text-sm font-semibold text-[#697077] transition hover:text-[#1d2125]"
        >
          {t.consentCancel}
        </button>

        <p className="mt-2 text-center text-[11px] leading-relaxed text-[#697077]/80">
          {t.consentLegal}{' '}
          <a
            href={OFFICIAL.dataPolicyUrl}
            target="_blank"
            rel="noopener noreferrer"
            className="font-semibold text-[#5849eb] underline underline-offset-2"
          >
            {t.consentPolicyLink}
          </a>
        </p>
      </div>
    </div>
  );
}
