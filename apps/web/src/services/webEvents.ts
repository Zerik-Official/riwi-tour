import { version } from '../../package.json';
import { getAnalyticsConsent } from './analyticsConsent';
import { getVisitIdentity } from './visitIdentity';

const CONTRACT_VERSION = 1;
const API_BASE = (import.meta.env.VITE_API_URL ?? '').trim().replace(/\/$/, '');

/** Events of the analytics contract that this page sends, with their properties. None carries personal data. */
interface WebEvents {
  interest_form_opened: { source_ref?: string };
  interest_form_submitted: { campus_interest: string; source_ref?: string };
  interest_form_failed: { error_codes: string[] };
  consent_accepted: { terms_version: string };
}

/**
 * Sends an event with the envelope of `docs/en/analytics-contract.md`. It does nothing unless the visitor accepted
 * the analytics, and a failure never reaches the visitor.
 */
export function sendWebEvent<T extends keyof WebEvents>(type: T, properties: WebEvents[T]): void {
  if (!API_BASE || getAnalyticsConsent() !== 'granted') return;
  const { visitorUuid, sessionId } = getVisitIdentity();
  const event = {
    event_id: crypto.randomUUID(),
    type,
    occurred_at: Date.now() / 1000,
    visitor_uuid: visitorUuid,
    session_id: sessionId,
    source: 'web',
    app_version: version,
    properties,
    contract_version: CONTRACT_VERSION,
  };
  fetch(`${API_BASE}/analytics/events`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(event),
    keepalive: true,
  }).catch(() => undefined);
}
