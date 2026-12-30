import { type RefObject, useEffect, useRef, useState } from 'react';
import {
  type ExperienceIdentity,
  type ExperienceLayout,
  type ExperienceState,
  type GameMessage,
  parseGameMessage,
  postToGame,
} from '../services/experienceBridge';
import type { Locale } from '../types/analytics';

interface ExperienceBridgeOptions {
  /**
   * Whether the visitor accepted the analytics, or `null` until they decide. Nothing is sent meanwhile, because the
   * game takes the first decision it receives and keeps it until it loads again.
   */
  analytics: boolean | null;
  layout: ExperienceLayout;
  locale: Locale;
  /** Called when the game asks to return to the website. */
  onCollapseRequested?: () => void;
}

interface ExperienceBridge {
  /** Identity announced by the game, or `null` until the visitor accepts the analytics. */
  identity: ExperienceIdentity | null;
  /** Last state reported by the game. */
  state: ExperienceState;
  /** Whether a menu of the game is open and needs the screen for itself. */
  menuOpen: boolean;
}

/**
 * Talks to the game that runs in an iframe of the same origin.
 *
 * The game announces `loading` as soon as it listens, and the page answers with its consent, layout and language,
 * so nothing is lost if the iframe loads after the page. Later changes of the options are sent as they happen.
 * Messages from another window or origin are ignored.
 *
 * @param frameRef Ref of the iframe that hosts the game.
 * @param options Consent, layout and language of the page.
 */
export function useExperienceBridge(
  frameRef: RefObject<HTMLIFrameElement | null>,
  options: ExperienceBridgeOptions,
): ExperienceBridge {
  const [identity, setIdentity] = useState<ExperienceIdentity | null>(null);
  const [state, setState] = useState<ExperienceState>('loading');
  const [menuOpen, setMenuOpen] = useState(false);
  const latest = useRef(options);
  latest.current = options;

  useEffect(() => {
    const sendAll = () => {
      const { analytics, layout, locale } = latest.current;
      if (analytics !== null) postToGame(frameRef.current, { type: 'riwi:consent', analytics });
      postToGame(frameRef.current, { type: 'riwi:locale', locale });
      postToGame(frameRef.current, { type: 'riwi:layout', mode: layout });
    };

    const handle = (message: GameMessage) => {
      if (message.type === 'riwi:ready') {
        setIdentity({
          visitorUuid: message.visitorUuid,
          sessionId: message.sessionId,
          experienceVersion: message.experienceVersion,
        });
      } else if (message.type === 'riwi:state') {
        setState(message.state);
        if (message.state === 'loading') {
          setMenuOpen(false);
          sendAll();
        }
      } else if (message.type === 'riwi:menu') {
        setMenuOpen(message.open);
      } else if (message.type === 'riwi:request_collapse') {
        latest.current.onCollapseRequested?.();
      }
    };

    const onMessage = (event: MessageEvent) => {
      if (event.origin !== window.location.origin) return;
      if (event.source === null || event.source !== frameRef.current?.contentWindow) return;
      const message = parseGameMessage(event.data);
      if (message) handle(message);
    };

    window.addEventListener('message', onMessage);
    return () => window.removeEventListener('message', onMessage);
  }, [frameRef]);

  useEffect(() => {
    if (options.analytics === null) return;
    postToGame(frameRef.current, { type: 'riwi:consent', analytics: options.analytics });
  }, [frameRef, options.analytics]);

  useEffect(() => {
    postToGame(frameRef.current, { type: 'riwi:locale', locale: options.locale });
  }, [frameRef, options.locale]);

  useEffect(() => {
    postToGame(frameRef.current, { type: 'riwi:layout', mode: options.layout });
  }, [frameRef, options.layout]);

  return { identity, state, menuOpen };
}
