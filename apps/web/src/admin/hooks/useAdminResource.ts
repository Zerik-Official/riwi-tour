import { type Dispatch, type SetStateAction, useCallback, useEffect, useState } from 'react';
import { adminRequest } from '../services/adminApi';

interface AdminResource<T> {
  /** Last answer, kept while another one loads. `null` until the first one arrives. */
  data: T | null;
  /** Failure of the last attempt, or `null`. */
  error: unknown;
  loading: boolean;
  reload: () => void;
  /** Replaces the data with the answer of a change. */
  setData: Dispatch<SetStateAction<T | null>>;
}

/**
 * Loads an admin resource and loads it again when its path changes.
 *
 * @param path Path of the resource, or `null` to wait.
 */
export function useAdminResource<T>(path: string | null): AdminResource<T> {
  const [data, setData] = useState<T | null>(null);
  const [error, setError] = useState<unknown>(null);
  const [loading, setLoading] = useState(path !== null);
  const [attempt, setAttempt] = useState(0);

  useEffect(() => {
    if (path === null) {
      setLoading(false);
      return;
    }
    const controller = new AbortController();
    setLoading(true);
    setError(null);
    adminRequest<T>(path, { signal: controller.signal })
      .then((answer) => {
        if (!controller.signal.aborted) setData(answer);
      })
      .catch((failure: unknown) => {
        if (!controller.signal.aborted) setError(failure);
      })
      .finally(() => {
        if (!controller.signal.aborted) setLoading(false);
      });
    return () => controller.abort();
  }, [path, attempt]);

  const reload = useCallback(() => setAttempt((current) => current + 1), []);
  return { data, error, loading, reload, setData };
}
