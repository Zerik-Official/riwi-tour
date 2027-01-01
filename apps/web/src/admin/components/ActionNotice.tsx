import { CheckCircle2, CircleAlert, X } from 'lucide-react';
import { useAdminPreferences } from '../AdminPreferences';
import type { ActionResult } from '../hooks/useAdminAction';

/** Announces the result of the last change. It stays until the next one or until it is closed. */
export default function ActionNotice({ result, onDismiss }: { result: ActionResult | null; onDismiss: () => void }) {
  const { copy } = useAdminPreferences();
  const Icon = result?.tone === 'error' ? CircleAlert : CheckCircle2;
  return (
    <div className="adm-toast-area" role="status">
      {result && (
        <div className="adm-toast" data-tone={result.tone}>
          <Icon aria-hidden="true" />
          <p>{result.text}</p>
          <button type="button" className="adm-icon-button" aria-label={copy.close} onClick={onDismiss}>
            <X aria-hidden="true" />
          </button>
        </div>
      )}
    </div>
  );
}
