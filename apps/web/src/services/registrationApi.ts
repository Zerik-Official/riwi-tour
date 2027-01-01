import { getAnalyticsConsent } from './analyticsConsent';
import { API_BASE, request } from './http';
import { getStoredVisitor } from './visitIdentity';

/** Options of `POST /registrations` (#16), in the order of the official form. */
export const DOCUMENT_TYPES = ['cc', 'ti', 'ce', 'passport', 'ppt', 'other'] as const;
export const CAMPUSES = ['medellin', 'barranquilla', 'armenia', 'san_andres'] as const;

export type DocumentType = (typeof DOCUMENT_TYPES)[number];
export type Campus = (typeof CAMPUSES)[number];

/** Data the visitor writes, in the format of the contract. */
export interface RegistrationData {
  first_name: string;
  last_name: string;
  email: string;
  document_type: DocumentType;
  document_number: string;
  /** E.164 number. */
  phone: string;
  /** `YYYY-MM-DD`. */
  birth_date: string;
  campus_interest: Campus;
}

/** Version of the published privacy notice. Without it nobody can register, because there is nothing to accept. */
export const TERMS_VERSION = (import.meta.env.VITE_TERMS_VERSION ?? '').trim();

/** Whether the site can receive registrations. */
export const registrationAvailable = Boolean(API_BASE && TERMS_VERSION);

/**
 * Registers the interest of a visitor. A person who is already registered gets the same answer as a new one.
 * The visit is linked only when the visitor accepted the analytics.
 *
 * @throws {ApiError} With the rejected fields on a `422`.
 */
export function submitRegistration(data: RegistrationData): Promise<void> {
  const visitor = getAnalyticsConsent() === 'granted' ? getStoredVisitor() : null;
  return request('/registrations', {
    method: 'POST',
    json: {
      ...data,
      terms_accepted: true,
      terms_version: TERMS_VERSION,
      source: 'web',
      ...(visitor && { visitor_uuid: visitor }),
    },
  });
}
