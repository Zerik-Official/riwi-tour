import { type ReactNode, useId, useLayoutEffect, useRef } from 'react';
import { X } from 'lucide-react';
import { useAdminPreferences } from '../AdminPreferences';

interface AdminDialogProps {
  title: string;
  /** Keeps the dialog open while a change is being saved. */
  locked?: boolean;
  wide?: boolean;
  onClose: () => void;
  children: ReactNode;
}

/**
 * Modal dialog. The browser keeps the focus inside and returns it to the control that opened it. A control with
 * `data-initial-focus` gets the focus when it opens.
 */
export default function AdminDialog({ title, locked = false, wide = false, onClose, children }: AdminDialogProps) {
  const { copy } = useAdminPreferences();
  const ref = useRef<HTMLDialogElement>(null);
  const titleId = useId();

  useLayoutEffect(() => {
    const dialog = ref.current;
    if (!dialog?.open) dialog?.showModal();
    dialog?.querySelector<HTMLElement>('[data-initial-focus]')?.focus();
    return () => dialog?.close();
  }, []);

  return (
    <dialog
      ref={ref}
      className={wide ? 'adm-dialog adm-dialog-wide' : 'adm-dialog'}
      aria-labelledby={titleId}
      onCancel={(event) => {
        event.preventDefault();
        if (!locked) onClose();
      }}
    >
      <header>
        <h2 id={titleId}>{title}</h2>
        <button type="button" className="adm-icon-button" aria-label={copy.close} disabled={locked} onClick={onClose}>
          <X aria-hidden="true" />
        </button>
      </header>
      {children}
    </dialog>
  );
}

interface ConfirmDialogProps {
  title: string;
  text: string;
  confirmLabel: string;
  busy: boolean;
  /** Failure of the last attempt. */
  error?: string | null;
  onConfirm: () => void;
  onClose: () => void;
}

/** Asks before a change that cannot be undone. The safe option has the focus. */
export function ConfirmDialog({ title, text, confirmLabel, busy, error, onConfirm, onClose }: ConfirmDialogProps) {
  const { copy } = useAdminPreferences();
  return (
    <AdminDialog title={title} locked={busy} onClose={onClose}>
      <p>{text}</p>
      {error && <p role="alert" className="adm-notice adm-notice-error">{error}</p>}
      <div className="adm-actions adm-dialog-actions">
        <button type="button" className="adm-button adm-button-quiet" data-initial-focus disabled={busy} onClick={onClose}>
          {copy.cancel}
        </button>
        <button type="button" className="adm-button adm-button-danger" disabled={busy} onClick={onConfirm}>
          {busy ? copy.saving : confirmLabel}
        </button>
      </div>
    </AdminDialog>
  );
}
