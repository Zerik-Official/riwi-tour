/** Decision of the visitor about the usage analytics. It never covers the personal data of the interest form. */
export type AnalyticsConsent = 'granted' | 'denied';

const CONSENT_KEY = 'riwi_analytics_consent';

/** Web events kept in the tab. See `trackEvent`. */
export const EVENTS_KEY = 'riwi_analytics_events';

/** Identifier that the game creates once the analytics is accepted. */
const VISITOR_KEY = 'riwi_visitor_uuid';

let current: AnalyticsConsent | null = null;

/** Returns the decision of the visitor, or `null` when there is none yet. */
export function getAnalyticsConsent(): AnalyticsConsent | null {
  if (current) return current;
  try {
    const stored = localStorage.getItem(CONSENT_KEY);
    if (stored === 'granted' || stored === 'denied') current = stored;
  } catch {
    /* Without storage the decision only lasts until the page is closed. */
  }
  return current;
}

/**
 * Stores the decision of the visitor. Rejecting also deletes the identifier and the events kept in the browser.
 *
 * @param consent The decision to store.
 */
export function saveAnalyticsConsent(consent: AnalyticsConsent): void {
  current = consent;
  try {
    localStorage.setItem(CONSENT_KEY, consent);
    if (consent === 'denied') {
      localStorage.removeItem(VISITOR_KEY);
      sessionStorage.removeItem(EVENTS_KEY);
    }
  } catch {
    /* Without storage the decision only lasts until the page is closed. */
  }
}
