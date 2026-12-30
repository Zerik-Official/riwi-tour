import type { AnalyticsEvent, DateRange, MetricsDataset, UtmParams } from '../types/analytics';
import { getMockMetrics } from '../data/mockMetrics';
import { EVENTS_KEY, getAnalyticsConsent } from './analyticsConsent';

const STORAGE_KEY = 'riwi_utm_params';

/**
 * Capa de servicios HTTP lista para conectar el Backend REST de RIWI.
 * Si se define VITE_API_URL en el entorno, los eventos y métricas se
 * consultan contra ese backend; en caso contrario se usan datos mock
 * locales (útiles para demostración y desarrollo sin backend).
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

/** Records an event of the page. It does nothing unless the visitor accepted the analytics. */
export async function trackEvent(event: AnalyticsEvent): Promise<void> {
  if (getAnalyticsConsent() !== 'granted') return;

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

export interface AssistantReply {
  text: string;
  action?: 'start_tour' | 'go_spaces' | 'go_aliados';
}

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

  if (q.includes('beca') || q.includes('costo') || q.includes('gratis') || q.includes('condonab') || q.includes('postul') || q.includes('scholar')) {
    return {
      text:
        locale === 'es'
          ? 'En RIWI ofrecemos becas 100% condonables con formación intensiva presencial. Cuando terminas tu entrenamiento y consigues empleo en tecnología, tu formación queda respaldada. Puedes postularte desde riwi.io en "Quiero ser Coder".'
          : 'At RIWI we offer 100% forgivable scholarships with intensive in-person training. You can apply directly at riwi.io under "I want to be a Coder".',
      action: 'go_aliados',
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
        ? '¡Soy el Zorro Astronauta de RIWI 🦊! Puedo contarte sobre nuestras becas 100% condonables, los 3 pilares de formación, la ubicación en Calle 40 #46-223, las 6 salas o abrir el Recorrido 3D.'
        : "I'm RIWI's Astronaut Fox 🦊! Ask me about our 100% forgivable scholarships, our 3 training pillars, our Calle 40 #46-223 campus, the 6 tour rooms, or starting the 3D tour.",
  };
}

export async function askRiwiAssistant(params: {
  message: string;
  sectionId: string;
  locale: 'es' | 'en';
}): Promise<AssistantReply> {
  if (API_BASE) {
    try {
      const controller = new AbortController();
      const timer = window.setTimeout(() => controller.abort(), 5000);
      const res = await fetch(`${API_BASE}/assistant/chat`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(params),
        signal: controller.signal,
      });
      window.clearTimeout(timer);
      if (res.ok) {
        const data = (await res.json()) as Partial<AssistantReply>;
        if (typeof data.text === 'string' && data.text.trim()) {
          return { text: data.text, action: data.action };
        }
      }
    } catch {
      /* fallback local si no hay backend de IA disponible */
    }
  }

  await new Promise((resolve) => setTimeout(resolve, 280));
  return buildLocalAssistantReply(params.message, params.locale);
}
