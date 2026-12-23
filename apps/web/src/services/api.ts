import type { AnalyticsEvent, DateRange, MetricsDataset, UtmParams } from '../types/analytics';
import { getMockMetrics } from '../data/mockMetrics';

const STORAGE_KEY = 'riwi_utm_params';
const EVENTS_KEY = 'riwi_analytics_events';

/**
 * Base URL of the RIWI REST backend. Without `VITE_API_URL`, metrics are mocked
 * and events stay in the browser.
 */
const API_BASE = (import.meta.env.VITE_API_URL as string | undefined)?.replace(/\/$/, '') ?? '';

export function readUtmFromLocation(): UtmParams {
  const params = new URLSearchParams(window.location.search);
  return {
    utm_source: params.get('utm_source')?.trim().toLowerCase() || 'directo',
    utm_medium: params.get('utm_medium')?.trim() || '',
    utm_campaign: params.get('utm_campaign')?.trim() || '',
  };
}

export function getStoredUtm(): UtmParams {
  try {
    const raw = sessionStorage.getItem(STORAGE_KEY);
    if (raw) return JSON.parse(raw) as UtmParams;
  } catch {
    /* sessionStorage no disponible: se captura de nuevo de la URL */
  }
  const fromUrl = readUtmFromLocation();
  try {
    sessionStorage.setItem(STORAGE_KEY, JSON.stringify(fromUrl));
  } catch {
    /* sin almacenamiento: la app sigue funcionando con los valores en memoria */
  }
  return fromUrl;
}

export function buildGodotUrl(utm: UtmParams): string {
  const q = new URLSearchParams();
  q.set('utm_source', utm.utm_source);
  if (utm.utm_medium) q.set('utm_medium', utm.utm_medium);
  if (utm.utm_campaign) q.set('utm_campaign', utm.utm_campaign);
  return `/godot/index.html?${q.toString()}`;
}

export async function trackEvent(event: AnalyticsEvent): Promise<void> {
  try {
    const raw = sessionStorage.getItem(EVENTS_KEY);
    const events = raw ? (JSON.parse(raw) as AnalyticsEvent[]) : [];
    events.push(event);
    sessionStorage.setItem(EVENTS_KEY, JSON.stringify(events.slice(-200)));
  } catch {
    /* el tracking nunca debe romper la experiencia */
  }

  if (!API_BASE) return;
  try {
    await fetch(`${API_BASE}/analytics/events`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(event),
      keepalive: true,
    });
  } catch {
    /* fallo de red silencioso: la experiencia continúa */
  }
}

export async function fetchMetrics(range: DateRange): Promise<MetricsDataset> {
  if (API_BASE) {
    try {
      const res = await fetch(`${API_BASE}/analytics/metrics?range=${range}`);
      if (res.ok) return (await res.json()) as MetricsDataset;
    } catch {
      /* fallback a mock si el backend no responde */
    }
  }
  // Pequeña latencia simulada para que el panel se sienta como un servicio real.
  await new Promise((resolve) => setTimeout(resolve, 220));
  return getMockMetrics(range);
}

const ASSISTANT_ACTIONS = ['start_tour', 'go_spaces', 'go_aliados', 'open_official_channel'] as const;
const ASSISTANT_TIMEOUT_MS = 30_000;
const DEFAULT_RETRY_SECONDS = 10;
const MAX_HISTORY_TURNS = 6;
const MAX_HISTORY_TURN_CHARS = 600;

/** Longest visitor message accepted by `POST /assistant/chat`. */
export const ASSISTANT_MAX_MESSAGE_CHARS = 500;

/** Whether the chat answers with the unvalidated local demo replies when there is no backend. */
export const ASSISTANT_DEMO_MODE = !API_BASE && import.meta.env.VITE_ASSISTANT_DEMO === 'true';

export type AssistantAction = (typeof ASSISTANT_ACTIONS)[number];

/** One previous turn of the conversation, sent as context. */
export interface AssistantTurn {
  role: 'user' | 'assistant';
  text: string;
}

export interface AssistantReply {
  text: string;
  action?: AssistantAction;
}

/**
 * Result of a question. `reply` covers answers, fallbacks and refusals, which
 * are all normal messages; the other kinds let the visitor try again.
 */
export type AssistantResult =
  | ({ kind: 'reply' } & AssistantReply)
  | ({ kind: 'unavailable' } & AssistantReply)
  | { kind: 'rate_limited'; text: string; retryAfterSeconds: number };

const UNAVAILABLE_TEXT = {
  es: 'Ahora mismo no puedo responder. Inténtalo de nuevo en unos minutos o consulta los canales oficiales de RIWI.',
  en: "I can't answer right now. Please try again in a few minutes or check RIWI's official channels.",
};

const RATE_LIMITED_TEXT = {
  es: 'Estás preguntando muy rápido. Espera unos segundos e inténtalo de nuevo.',
  en: "You're asking very fast. Please wait a few seconds and try again.",
};

/** Demo-only keyword replies. They state facts the team has not validated (issue #5). */
function buildLocalAssistantReply(query: string, locale: 'es' | 'en'): AssistantReply {
  const q = query.toLowerCase();

  if (q.includes('3d') || q.includes('recorrido') || q.includes('iniciar') || q.includes('tour') || q.includes('godot')) {
    return {
      text:
        locale === 'es'
          ? '¡Perfecto! El recorrido 3D dura entre 4 y 6 minutos, no requiere descargar ninguna app y te lleva por las 6 salas de la sede Barranquilla. Pulsa "Abrir Recorrido 3D" aquí abajo o en la ventana interactiva para comenzar.'
          : 'Great! The 3D tour takes 4 to 6 minutes, requires no app download, and guides you through all 6 rooms of our Barranquilla campus. Click below or use the 3D window to start!',
      action: 'start_tour',
    };
  }

  if (q.includes('dura') || q.includes('meses') || q.includes('how long') || q.includes('months')) {
    return {
      text:
        locale === 'es'
          ? 'La formación dura 10 meses, y hay 2 meses para la vinculación laboral. Es 100% presencial, de lunes a viernes.'
          : 'The training lasts 10 months, and there are 2 months for job placement. It is 100% in person, Monday to Friday.',
    };
  }

  if (q.includes('beca') || q.includes('costo') || q.includes('gratis') || q.includes('condonab') || q.includes('postul') || q.includes('scholar')) {
    return {
      text:
        locale === 'es'
          ? '¡Buena pregunta! Todavía no tengo esa información confirmada y prefiero no darte un dato equivocado. En los canales oficiales de RIWI te pueden ayudar.'
          : "Good question! I don't have that information confirmed yet, and I'd rather not give you a wrong answer. RIWI's official channels can help you.",
      action: 'open_official_channel',
    };
  }

  if (q.includes('donde') || q.includes('dónde') || q.includes('ubic') || q.includes('direcc') || q.includes('calle') || q.includes('sede') || q.includes('where') || q.includes('address')) {
    return {
      text:
        locale === 'es'
          ? 'Nuestra sede en Barranquilla está ubicada en la Calle 40 #46-223, Barranquilla, Atlántico. ¡Puedes recorrerla por dentro en 3D desde aquí mismo!'
          : 'Our Barranquilla campus is located at Calle 40 #46-223, Barranquilla, Colombia. You can explore every space right here in 3D!',
      action: 'go_spaces',
    };
  }

  if (q.includes('aprend') || q.includes('pilar') || q.includes('ingles') || q.includes('inglés') || q.includes('ia') || q.includes('codigo') || q.includes('código') || q.includes('learn') || q.includes('curriculum')) {
    return {
      text:
        locale === 'es'
          ? 'La formación se basa en 3 pilares: 1) Desarrollo de Software + Inteligencia Artificial 100% práctico desde el día uno, 2) Inglés integrado diariamente y 3) Habilidades para la Vida y trabajo en equipo.'
          : 'Training is built on 3 pillars: 1) 100% practical Software Development + AI from day one, 2) Daily integrated English, and 3) Life Skills & teamwork.',
      action: 'go_spaces',
    };
  }

  if (q.includes('sala') || q.includes('espacio') || q.includes('aula') || q.includes('proyecto') || q.includes('room') || q.includes('space')) {
    return {
      text:
        locale === 'es'
          ? 'El recorrido tiene 6 paradas: 01 Fachada y Recepción, 02 Aula de Desarrollo, 03 Aula de Inglés, 04 Espacio Socioemocional, 05 Zona de Proyectos y 06 Cierre y Empleabilidad.'
          : 'The tour covers 6 stops: 01 Facade & Reception, 02 Development Classroom, 03 English Classroom, 04 Socio-emotional Space, 05 Projects Zone, and 06 Closing & Employability.',
      action: 'go_spaces',
    };
  }

  if (q.includes('empres') || q.includes('talent') || q.includes('aliad') || q.includes('coworking') || q.includes('contrat') || q.includes('hire')) {
    return {
      text:
        locale === 'es'
          ? 'Conectamos empresas con talento Tech nativo en IA formado en nuestra sede, además de ofrecer espacios de coworking en Barranquilla. Revisa la sección "Aliados" o visita riwi.io.'
          : 'We connect companies with AI-native Tech talent trained on campus and offer coworking spaces in Barranquilla. Check the Allies section or visit riwi.io.',
      action: 'go_aliados',
    };
  }

  return {
    text:
      locale === 'es'
        ? '¡Soy Riwito, el zorro de RIWI! Puedo contarte sobre los 3 pilares de formación, cuánto dura, dónde queda la sede y sus espacios, o abrir el Recorrido 3D.'
        : "I'm Riwito, RIWI's fox! Ask me about the 3 training pillars, how long the training is, where the campus is and its spaces, or start the 3D tour.",
  };
}

function parseAction(value: unknown): AssistantAction | undefined {
  return ASSISTANT_ACTIONS.find((action) => action === value);
}

function parseText(value: unknown): string | undefined {
  return typeof value === 'string' && value.trim() ? value : undefined;
}

/**
 * Sends a visitor question to `POST /assistant/chat`.
 *
 * Never rejects: a network failure, a timeout or an unexpected response becomes
 * an `unavailable` result with a safe text.
 *
 * @param params.history Previous turns, oldest first. Only the last ones are sent.
 */
export async function askRiwiAssistant(params: {
  message: string;
  sectionId: string;
  locale: 'es' | 'en';
  history: AssistantTurn[];
}): Promise<AssistantResult> {
  const { message, sectionId, locale, history } = params;
  const unavailable: AssistantResult = {
    kind: 'unavailable',
    text: UNAVAILABLE_TEXT[locale],
    action: 'open_official_channel',
  };

  if (ASSISTANT_DEMO_MODE) {
    await new Promise((resolve) => setTimeout(resolve, 280));
    return { kind: 'reply', ...buildLocalAssistantReply(message, locale) };
  }
  if (!API_BASE) return unavailable;

  const controller = new AbortController();
  const timer = window.setTimeout(() => controller.abort(), ASSISTANT_TIMEOUT_MS);
  try {
    const res = await fetch(`${API_BASE}/assistant/chat`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        message,
        locale,
        section_id: sectionId,
        history: history.slice(-MAX_HISTORY_TURNS).map(({ role, text }) => ({
          role,
          text: Array.from(text).slice(0, MAX_HISTORY_TURN_CHARS).join(''),
        })),
      }),
      signal: controller.signal,
    });
    const data = (await res.json().catch(() => ({}))) as Record<string, unknown>;

    if (res.status === 429) {
      const seconds = Number(data.retry_after ?? res.headers.get('Retry-After'));
      return {
        kind: 'rate_limited',
        text: RATE_LIMITED_TEXT[locale],
        retryAfterSeconds: Number.isFinite(seconds) && seconds > 0 ? Math.ceil(seconds) : DEFAULT_RETRY_SECONDS,
      };
    }

    const text = parseText(data.text);
    if (res.ok && text) return { kind: 'reply', text, action: parseAction(data.action) };
    return text ? { ...unavailable, text } : unavailable;
  } catch {
    return unavailable;
  } finally {
    window.clearTimeout(timer);
  }
}
