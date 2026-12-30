import { useEffect, useRef } from 'react';
import { Gamepad2 } from 'lucide-react';
import { UI } from '../data/riwiContent';
import type { Locale } from '../types/analytics';

interface ResumeDialogProps {
  open: boolean;
  locale: Locale;
  /** Called to go back to the experience. */
  onResume: () => void;
  /** Called to stay on the website. */
  onDismiss: () => void;
}

/**
 * Offers to go back to the experience after the page was reloaded inside it.
 * The game asks by itself whether to continue from the saved position or to start over.
 */
export default function ResumeDialog({ open, locale, onResume, onDismiss }: ResumeDialogProps) {
  const resumeRef = useRef<HTMLButtonElement>(null);
  const t = UI[locale];

  useEffect(() => {
    if (!open) return;
    resumeRef.current?.focus();
    const onKey = (event: KeyboardEvent) => {
      if (event.key === 'Escape') onDismiss();
    };
    window.addEventListener('keydown', onKey);
    document.body.style.overflow = 'hidden';
    return () => {
      window.removeEventListener('keydown', onKey);
      document.body.style.overflow = '';
    };
  }, [open, onDismiss]);

  if (!open) return null;

  return (
    <div
      className="fixed inset-0 z-[70] flex items-end justify-center bg-[#171e4a]/60 backdrop-blur-sm sm:items-center sm:p-4"
      style={{ height: '100dvh' }}
      role="dialog"
      aria-modal="true"
      aria-labelledby="resume-title"
      aria-describedby="resume-text"
    >
      <div className="animate-fade-up w-full max-w-md rounded-t-[20px] border border-white/40 bg-white p-6 shadow-[0_24px_70px_rgba(23,30,74,0.35)] sm:rounded-[20px] sm:p-7">
        <span className="flex h-11 w-11 items-center justify-center rounded-[10px] bg-[#e1deff] text-[#6b5cff]">
          <Gamepad2 aria-hidden="true" className="h-6 w-6" />
        </span>
        <h2 id="resume-title" className="mt-4 text-lg font-bold leading-tight text-[#1d2125]">
          {t.resumeTitle}
        </h2>
        <p id="resume-text" className="mt-2 text-sm leading-relaxed text-[#697077]">
          {t.resumeText}
        </p>
        <button
          ref={resumeRef}
          type="button"
          onClick={onResume}
          className="mt-5 min-h-[52px] w-full rounded-full bg-[#6b5cff] text-[15px] font-bold text-white transition hover:bg-[#5849eb] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#6b5cff]"
        >
          {t.resumeAccept}
        </button>
        <button
          type="button"
          onClick={onDismiss}
          className="mt-1 min-h-[44px] w-full rounded-full text-sm font-semibold text-[#697077] transition hover:text-[#1d2125]"
        >
          {t.hudCollapse}
        </button>
      </div>
    </div>
  );
}
