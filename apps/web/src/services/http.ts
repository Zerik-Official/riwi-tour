/** Base URL of the backend, without a trailing slash. It is empty when `VITE_API_URL` is not set. */
export const API_BASE = (import.meta.env.VITE_API_URL ?? '').trim().replace(/\/$/, '');

const REQUEST_TIMEOUT_MS = 20_000;
const UPLOAD_TIMEOUT_MS = 180_000;

/** Codes of the failures that happen before the backend answers. Any other code comes from the backend. */
export const CLIENT_ERROR = {
  network: 'network_error',
  notConfigured: 'not_configured',
  invalidResponse: 'invalid_response',
} as const;

/** One rejected field of a `422` answer. */
export interface FieldError {
  field: string;
  code: string;
}

/** Failure of a request to the backend. `status` is `0` when there was no answer. */
export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    readonly fields: FieldError[] = [],
    readonly retryAfterSeconds: number | null = null,
  ) {
    super(code);
    this.name = 'ApiError';
  }
}

interface RequestOptions {
  method?: 'GET' | 'POST' | 'PUT' | 'PATCH' | 'DELETE';
  /** Body sent as JSON. */
  json?: unknown;
  /** Body sent as `multipart/form-data`. */
  form?: FormData;
  /** Sends the session cookie. Only the admin panel needs it. */
  withSession?: boolean;
  signal?: AbortSignal;
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null;
}

function parseFields(value: unknown): FieldError[] {
  if (!Array.isArray(value)) return [];
  return value.flatMap((item) =>
    isRecord(item) && typeof item.field === 'string' && typeof item.code === 'string'
      ? [{ field: item.field, code: item.code }]
      : [],
  );
}

async function toApiError(response: Response): Promise<ApiError> {
  const body: unknown = await response.json().catch(() => null);
  const data = isRecord(body) ? body : {};
  const seconds = Number(data.retry_after ?? response.headers.get('Retry-After'));
  return new ApiError(
    response.status,
    typeof data.code === 'string' ? data.code : `http_${response.status}`,
    parseFields(data.errors),
    Number.isFinite(seconds) && seconds > 0 ? Math.ceil(seconds) : null,
  );
}

/**
 * Sends a request to the backend and returns the raw response.
 *
 * @throws {ApiError} When the backend is not configured, does not answer or answers with an error.
 */
export async function requestRaw(path: string, options: RequestOptions = {}): Promise<Response> {
  const { method = 'GET', json, form, withSession = false, signal } = options;
  if (!API_BASE) throw new ApiError(0, CLIENT_ERROR.notConfigured);

  const timeout = AbortSignal.timeout(form ? UPLOAD_TIMEOUT_MS : REQUEST_TIMEOUT_MS);
  let response: Response;
  try {
    response = await fetch(`${API_BASE}${path}`, {
      method,
      credentials: withSession ? 'include' : 'omit',
      headers: json === undefined ? undefined : { 'Content-Type': 'application/json' },
      body: json === undefined ? form : JSON.stringify(json),
      signal: signal ? AbortSignal.any([signal, timeout]) : timeout,
    });
  } catch {
    throw new ApiError(0, CLIENT_ERROR.network);
  }
  if (!response.ok) throw await toApiError(response);
  return response;
}

/**
 * Sends a request to the backend and returns its JSON body, or `undefined` for an empty answer.
 *
 * @throws {ApiError} For the same reasons as {@link requestRaw}, or when the body is not valid JSON.
 */
export async function request<T>(path: string, options: RequestOptions = {}): Promise<T> {
  const response = await requestRaw(path, options);
  if (response.status === 204) return undefined as T;
  try {
    return (await response.json()) as T;
  } catch {
    throw new ApiError(response.status, CLIENT_ERROR.invalidResponse);
  }
}
