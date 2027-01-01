import { ApiError, CLIENT_ERROR } from '../services/http';
import type { AdminCopy } from './adminCopy';

const DEFAULT_WAIT_SECONDS = 30;

/** Explains a failed request to the administrator. The details of the backend are never shown. */
export function errorText(error: unknown, copy: AdminCopy): string {
  if (!(error instanceof ApiError)) return copy.errors.unknown;
  if (error.code === CLIENT_ERROR.notConfigured) return copy.errors.notConfigured;
  if (error.status === 0) return copy.errors.network;
  if (error.status === 403) return copy.errors.forbidden;
  if (error.status === 404) return copy.errors.notFound;
  if (error.status === 429) return copy.errors.rateLimited(error.retryAfterSeconds ?? DEFAULT_WAIT_SECONDS);
  if (error.status >= 500) return copy.errors.unavailable;
  return copy.errors.unknown;
}
