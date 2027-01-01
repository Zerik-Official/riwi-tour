import { useCallback, useState } from 'react';
import { useAdminPreferences } from '../AdminPreferences';
import { errorText } from '../errorText';

export interface ActionResult {
  tone: 'success' | 'error';
  text: string;
}

interface ActionTexts<T> {
  done: (answer: T) => string;
  failed: string;
}

/**
 * Runs the changes of a view and keeps their result to announce it.
 *
 * `run` resolves to `true` when the backend accepted the change. Until then the view keeps its previous state.
 * `announce` shows the result of a change that a form made on its own.
 */
export function useAdminAction() {
  const { copy } = useAdminPreferences();
  const [busy, setBusy] = useState<ReadonlySet<string>>(new Set());
  const [result, setResult] = useState<ActionResult | null>(null);

  const run = async <T,>(
    key: string,
    change: () => Promise<T>,
    apply: (answer: T) => void,
    texts: ActionTexts<T>,
  ): Promise<boolean> => {
    setBusy((current) => new Set(current).add(key));
    setResult(null);
    try {
      const answer = await change();
      apply(answer);
      setResult({ tone: 'success', text: texts.done(answer) });
      return true;
    } catch (error) {
      setResult({ tone: 'error', text: `${texts.failed} ${errorText(error, copy)}` });
      return false;
    } finally {
      setBusy((current) => new Set([...current].filter((item) => item !== key)));
    }
  };

  const dismiss = useCallback(() => setResult(null), []);
  return { busy, result, run, announce: setResult, dismiss };
}
