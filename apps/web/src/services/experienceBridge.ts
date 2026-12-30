import type { Locale } from '../types/analytics';

/** Version of the messages exchanged with the game. */
export const BRIDGE_VERSION = 1;

/** Layout the page reports to the game. */
export type ExperienceLayout = 'expanded' | 'collapsed';

/** State of the experience reported by the game. */
export type ExperienceState = 'loading' | 'choose' | 'active' | 'error';

/** Identity the game creates once the visitor accepted the analytics. */
export interface ExperienceIdentity {
  visitorUuid: string;
  sessionId: string;
  experienceVersion: string;
}

/** Messages the game sends to the page. */
export type GameMessage =
  | ({ type: 'riwi:ready' } & ExperienceIdentity)
  | { type: 'riwi:state'; state: ExperienceState }
  | { type: 'riwi:error'; stage: string; code: string }
  | { type: 'riwi:menu'; open: boolean }
  | { type: 'riwi:request_collapse' };

/** Messages the page sends to the game. */
export type PageMessage =
  | { type: 'riwi:consent'; analytics: boolean }
  | { type: 'riwi:layout'; mode: ExperienceLayout }
  | { type: 'riwi:locale'; locale: Locale };

const UUID_V4 = /^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/;
const STATES: readonly string[] = ['loading', 'choose', 'active', 'error'];

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === 'object' && value !== null;
}

/**
 * Validates a message coming from the game.
 *
 * @param data The `data` of a `message` event.
 * @returns The typed message, or `null` when it is not a valid message of the bridge.
 */
export function parseGameMessage(data: unknown): GameMessage | null {
  if (!isRecord(data) || data.version !== BRIDGE_VERSION || typeof data.type !== 'string') return null;
  switch (data.type) {
    case 'riwi:ready':
      if (
        typeof data.visitor_uuid === 'string' && UUID_V4.test(data.visitor_uuid) &&
        typeof data.session_id === 'string' && UUID_V4.test(data.session_id) &&
        typeof data.experience_version === 'string'
      ) {
        return {
          type: data.type,
          visitorUuid: data.visitor_uuid,
          sessionId: data.session_id,
          experienceVersion: data.experience_version,
        };
      }
      return null;
    case 'riwi:state':
      return typeof data.state === 'string' && STATES.includes(data.state)
        ? { type: data.type, state: data.state as ExperienceState }
        : null;
    case 'riwi:error':
      return typeof data.stage === 'string' && typeof data.code === 'string'
        ? { type: data.type, stage: data.stage, code: data.code }
        : null;
    case 'riwi:menu':
      return typeof data.open === 'boolean' ? { type: data.type, open: data.open } : null;
    case 'riwi:request_collapse':
      return { type: data.type };
    default:
      return null;
  }
}

/**
 * Sends a message to the game. The target origin is the one of the page, so no other site can read it.
 *
 * @param frame The iframe that hosts the game.
 * @param message The message to send.
 */
export function postToGame(frame: HTMLIFrameElement | null, message: PageMessage): void {
  frame?.contentWindow?.postMessage({ ...message, version: BRIDGE_VERSION }, window.location.origin);
}
