import type { ReactNode } from 'react';
import { OFFICIAL } from '../../data/riwiContent';
import { registrationAvailable } from '../../services/registrationApi';

interface CoderCtaProps {
  className: string;
  onOpenForm: () => void;
  /** Called when the visitor leaves to the official site, because this site cannot receive registrations. */
  onFollow?: () => void;
  children: ReactNode;
}

/** Call to action for future coders. It opens the interest form, or the official site when the form is not available. */
export default function CoderCta({ className, onOpenForm, onFollow, children }: CoderCtaProps) {
  if (registrationAvailable) {
    return (
      <button type="button" className={`${className} w-full cursor-pointer text-left`} onClick={onOpenForm}>
        {children}
      </button>
    );
  }
  return (
    <a className={className} href={OFFICIAL.riwiUrl} target="_blank" rel="noopener noreferrer" onClick={onFollow}>
      {children}
    </a>
  );
}
