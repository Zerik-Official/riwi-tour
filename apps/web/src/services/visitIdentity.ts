import type { ExperienceIdentity } from './experienceBridge';

/** Identifier of the browser. The game creates it too, with the same key and format. */
export const VISITOR_KEY = 'riwi_visitor_uuid';

const UUID_V4 = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/;

/** Browser and visit that an event belongs to. */
export type VisitIdentity = Pick<ExperienceIdentity, 'visitorUuid' | 'sessionId'>;

let current: VisitIdentity | null = null;

/** Returns the identifier kept in the browser, or `null` when there is none. */
export function getStoredVisitor(): string | null {
  try {
    const stored = localStorage.getItem(VISITOR_KEY);
    return stored && UUID_V4.test(stored) ? stored : null;
  } catch {
    return null;
  }
}

/** Adopts the identity the game announced, so the page and the game share one visit. */
export function announceIdentity({ visitorUuid, sessionId }: VisitIdentity): void {
  current = { visitorUuid, sessionId };
}

/** Forgets the visit when the visitor withdraws the analytics permission. */
export function forgetIdentity(): void {
  current = null;
}

/**
 * Returns the identity of the visit. Without one from the game, it uses the stored identifier or creates it.
 * Call it only after the visitor accepted the analytics.
 */
export function getVisitIdentity(): VisitIdentity {
  if (current) return current;
  const visitorUuid = getStoredVisitor() ?? crypto.randomUUID();
  current = { visitorUuid, sessionId: crypto.randomUUID() };
  try {
    localStorage.setItem(VISITOR_KEY, visitorUuid);
  } catch {
    /* Without storage the identity only lasts until the page is closed. */
  }
  return current;
}
