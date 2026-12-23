import { useEffect, useRef, useState } from 'react';
import { ArrowRight, ExternalLink, Play, RotateCcw, Send, Sparkles, X } from 'lucide-react';
import {
  ASSISTANT_DEMO_MODE,
  ASSISTANT_MAX_MESSAGE_CHARS,
  askRiwiAssistant,
  type AssistantAction,
  type AssistantTurn,
} from '../services/api';
import { OFFICIAL } from '../data/riwiContent';
import type { Locale } from '../types/analytics';

const FOX_IMG = '/assets/figma/riwi-fox-astronaut.png';
const CHAT_STORAGE_KEY = 'riwi_ai_assistant_history_v2';
const OPEN_STORAGE_KEY = 'riwi_ai_assistant_open';

export type LandingSectionId = 'inicio' | 'pilares' | 'recorrido' | 'espacios' | 'aliados' | 'sedes';

interface ChatMessage {
  id: string;
  role: 'assistant' | 'user';
  text: string;
  action?: AssistantAction;
  /** Greetings and errors are shown but never sent to the backend as history. */
  kind?: 'greeting' | 'error';
}

interface RiwiAiAssistantProps {
  activeSectionId: LandingSectionId;
  locale: Locale;
  hidden?: boolean;
  onStartTour: () => void;
  onNavigate: (id: string) => void;
}

const CONTEXT_BUBBLES: Record<Locale, Record<LandingSectionId, string>> = {
  es: {
    inicio: '¡Hola! Soy Riwito, el zorro de RIWI. ¿Quieres que te guíe por Barranquilla o entramos directo al 3D?',
    pilares: 'Aquí formamos talento Tech con IA, inglés diario y habilidades para la vida.',
    recorrido: 'En esta ventana puedes abrir el recorrido 3D sin instalar nada. ¿Listo?',
    espacios: 'Estos son los espacios de la sede. Pregúntame por cualquiera.',
    sedes: '¡Hola! ¿Quieres conocer nuestras sedes en Colombia?',
    aliados: 'Empresas líderes contratan a nuestros coders. ¿Quieres postularte?',
  },
  en: {
    inicio: "Hi! I'm Riwito, RIWI's fox. Want a tour around Barranquilla or jump straight into 3D?",
    pilares: 'Here we train Tech talent with AI, daily English, and life skills.',
    recorrido: 'In this window you can launch the 3D tour with zero installs. Ready?',
    espacios: 'These are the campus spaces. Ask me about any of them!',
    sedes: 'Hi! Would you like to discover our campuses in Colombia?',
    aliados: 'Leading companies hire our coders. Ready to apply?',
  },
};

const QUICK_CHIPS: Record<Locale, { label: string; isTour?: boolean }[]> = {
  es: [
    { label: '¿Cuánto dura la formación?' },
    { label: '¿Dónde queda la sede?' },
    { label: '¿Qué se aprende?' },
    { label: 'Iniciar Recorrido 3D', isTour: true },
  ],
  en: [
    { label: 'How long is the training?' },
    { label: 'Where is the campus?' },
    { label: 'What will I learn?' },
    { label: 'Start 3D Tour', isTour: true },
  ],
};

function getInitialMessages(locale: Locale): ChatMessage[] {
  try {
    const raw = sessionStorage.getItem(CHAT_STORAGE_KEY);
    if (raw) {
      const parsed = JSON.parse(raw) as ChatMessage[];
      if (Array.isArray(parsed) && parsed.length > 0) return parsed;
    }
  } catch {
    /* sessionStorage no disponible */
  }
  return [
    {
      id: 'welcome',
      kind: 'greeting',
      role: 'assistant',
      text:
        locale === 'es'
          ? '¡Hola! Soy Riwito, el zorro de RIWI. Pregúntame sobre la formación, la sede Barranquilla o sus espacios, o inicia el Recorrido 3D.'
          : "Hi! I'm Riwito, RIWI's fox. Ask me about the training, the Barranquilla campus or its spaces, or start the 3D Tour.",
    },
  ];
}

function getInitialOpen(): boolean {
  try {
    return sessionStorage.getItem(OPEN_STORAGE_KEY) === 'true';
  } catch {
    return false;
  }
}

function toHistory(messages: ChatMessage[]): AssistantTurn[] {
  return messages.filter((m) => !m.kind).map(({ role, text }) => ({ role, text }));
}

/**
 * Contextual chat of the RIWI astronaut fox in the bottom right corner.
 * It hides while GodotViewer is open and protects its inner scroll from the
 * section stepper through `[data-riwi-assistant]`.
 */
export default function RiwiAiAssistant({
  activeSectionId,
  locale,
  hidden = false,
  onStartTour,
  onNavigate,
}: RiwiAiAssistantProps) {
  const [open, setOpen] = useState(getInitialOpen);
  const [dismissedSection, setDismissedSection] = useState<LandingSectionId | null>(null);
  const [messages, setMessages] = useState<ChatMessage[]>(() => getInitialMessages(locale));
  const [input, setInput] = useState('');
  const [loading, setLoading] = useState(false);
  const [retryAt, setRetryAt] = useState<number | null>(null);
  const [waitSeconds, setWaitSeconds] = useState(0);
  const listRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    try {
      sessionStorage.setItem(CHAT_STORAGE_KEY, JSON.stringify(messages.slice(-40)));
    } catch {
      /* ignorar fallo de almacenamiento */
    }
  }, [messages]);

  useEffect(() => {
    try {
      sessionStorage.setItem(OPEN_STORAGE_KEY, String(open));
    } catch {
      /* storage unavailable: the chat keeps working in memory */
    }
  }, [open]);

  useEffect(() => {
    if (retryAt === null) return;
    const update = () => {
      const seconds = Math.max(0, Math.ceil((retryAt - Date.now()) / 1000));
      setWaitSeconds(seconds);
      if (seconds === 0) setRetryAt(null);
    };
    update();
    const timer = window.setInterval(update, 500);
    return () => window.clearInterval(timer);
  }, [retryAt]);

  useEffect(() => {
    // Al cambiar de sección, volvemos a mostrar la burbuja contextual si el chat está cerrado
    setDismissedSection(null);
  }, [activeSectionId]);

  useEffect(() => {
    if (!open || !listRef.current) return;
    listRef.current.scrollTop = listRef.current.scrollHeight;
  }, [messages, loading, open]);

  if (hidden) return null;

  const contextualPrompt = CONTEXT_BUBBLES[locale][activeSectionId];
  const showContextualBubble = !open && dismissedSection !== activeSectionId;

  const blocked = loading || retryAt !== null;

  const requestReply = async (question: ChatMessage, previous: ChatMessage[]) => {
    setMessages([...previous, question]);
    setLoading(true);

    const result = await askRiwiAssistant({
      message: question.text,
      sectionId: activeSectionId,
      locale,
      history: toHistory(previous),
    });

    setMessages((prev) => [
      ...prev,
      {
        id: `a-${Date.now()}`,
        role: 'assistant',
        text: result.text,
        action: result.kind === 'rate_limited' ? undefined : result.action,
        kind: result.kind === 'reply' ? undefined : 'error',
      },
    ]);
    if (result.kind === 'rate_limited') {
      setWaitSeconds(result.retryAfterSeconds);
      setRetryAt(Date.now() + result.retryAfterSeconds * 1000);
    }
    setLoading(false);
  };

  const sendMessage = async (rawText: string, triggerTourIfAsked = false) => {
    const trimmed = rawText.trim();
    if (!trimmed || blocked) return;

    setInput('');
    if (triggerTourIfAsked) onStartTour();
    await requestReply({ id: `u-${Date.now()}`, role: 'user', text: trimmed }, messages);
  };

  const retryLast = async () => {
    const question = messages[messages.length - 2];
    if (blocked || question?.role !== 'user') return;
    await requestReply(question, messages.slice(0, -2));
  };

  const resetChat = () => {
    const initial: ChatMessage[] = [
      {
        id: `welcome-${Date.now()}`,
        kind: 'greeting',
        role: 'assistant',
        text:
          locale === 'es'
            ? '¡Listo, reiniciamos el chat! ¿Qué te gustaría saber de la sede RIWI Barranquilla?'
            : 'Chat cleared! What would you like to know about the RIWI Barranquilla campus?',
      },
    ];
    setMessages(initial);
  };

  return (
    <div
      data-riwi-assistant="true"
      className="fixed bottom-16 right-4 z-40 flex flex-col items-end gap-3 md:bottom-5 md:right-5"
    >
      {/* Panel de Chat */}
      {open && (
        <section
          aria-label={locale === 'es' ? 'Riwito, asistente de IA de RIWI' : 'Riwito, RIWI AI assistant'}
          className="animate-fade-up flex h-[480px] max-h-[75dvh] w-[calc(100vw-2rem)] flex-col overflow-hidden rounded-2xl border border-slate-200 bg-white shadow-2xl sm:w-[360px]"
        >
          {/* Header del chat */}
          <header className="flex items-center justify-between gap-2 border-b border-slate-100 bg-gradient-to-r from-[#F6F5FF] to-white px-4 py-3">
            <div className="flex items-center gap-2.5">
              <div className="relative h-10 w-10 shrink-0 overflow-hidden rounded-full border-2 border-[#6B5CE7] bg-white">
                <img
                  src={FOX_IMG}
                  alt="Zorro Astronauta RIWI"
                  className="w-full h-full object-cover object-top scale-125"
                />
                <span
                  className="absolute bottom-0 right-0 h-2.5 w-2.5 rounded-full border-2 border-white bg-emerald-500"
                  aria-hidden="true"
                />
              </div>
              <div className="min-w-0">
                <div className="flex items-center gap-1.5">
                  <strong className="truncate text-[13px] font-bold text-[#131A38]">
                    Riwito
                  </strong>
                  <span className="rounded bg-[#131A38] px-1.5 py-0.5 font-mono text-[9px] font-bold text-[#AAA2FF]">
                    &lt;/Riwi&gt;
                  </span>
                </div>
                <p className="flex items-center gap-1.5 text-[11px] font-medium text-emerald-600">
                  <span className="animate-live-dot h-1.5 w-1.5 rounded-full bg-emerald-500" />
                  {ASSISTANT_DEMO_MODE
                    ? locale === 'es'
                      ? 'Modo demo: información sin validar'
                      : 'Demo mode: unvalidated information'
                    : locale === 'es'
                      ? 'IA en línea'
                      : 'AI online'}
                </p>
              </div>
            </div>

            <div className="flex items-center gap-1">
              <button
                type="button"
                onClick={resetChat}
                disabled={loading}
                title={locale === 'es' ? 'Nueva conversación' : 'Reset chat'}
                aria-label={locale === 'es' ? 'Nueva conversación' : 'Reset chat'}
                className="flex h-8 w-8 items-center justify-center rounded-full text-[#64748B] transition hover:bg-slate-100 hover:text-[#131A38]"
              >
                <RotateCcw className="h-4 w-4" />
              </button>
              <button
                type="button"
                onClick={() => setOpen(false)}
                aria-label={locale === 'es' ? 'Cerrar asistente' : 'Close assistant'}
                className="flex h-8 w-8 items-center justify-center rounded-full text-[#64748B] transition hover:bg-slate-100 hover:text-[#131A38]"
              >
                <X className="h-4 w-4" />
              </button>
            </div>
          </header>

          {/* Historial de mensajes */}
          <div
            ref={listRef}
            role="log"
            aria-live="polite"
            className="flex-1 space-y-3 overflow-y-auto bg-[#F8FAFC] px-3.5 py-3"
          >
            {messages.map((m, index) => (
              <div
                key={m.id}
                className={`flex ${m.role === 'user' ? 'justify-end' : 'justify-start'}`}
              >
                <div
                  className={`max-w-[85%] rounded-2xl px-3.5 py-2.5 text-[13px] leading-relaxed ${
                    m.role === 'user'
                      ? 'rounded-br-sm bg-[#6B5CE7] text-white shadow-sm'
                      : m.kind === 'error'
                        ? 'rounded-bl-sm border border-amber-300 bg-amber-50 text-[#131A38] shadow-xs'
                        : 'rounded-bl-sm border border-slate-200/80 bg-white text-[#131A38] shadow-xs'
                  }`}
                >
                  <p className="whitespace-pre-line break-words">{m.text}</p>

                  {m.role === 'assistant' && m.action === 'start_tour' && (
                    <button
                      type="button"
                      onClick={onStartTour}
                      className="mt-2.5 inline-flex items-center gap-1.5 rounded-full bg-[#6B5CE7] px-3 py-1.5 text-[11px] font-semibold text-white transition hover:bg-[#5B4CD6]"
                    >
                      <Play className="h-3 w-3" />
                      {locale === 'es' ? 'Abrir Recorrido 3D' : 'Open 3D Tour'}
                    </button>
                  )}

                  {m.role === 'assistant' && m.action === 'go_spaces' && (
                    <button
                      type="button"
                      onClick={() => onNavigate('espacios')}
                      className="mt-2.5 inline-flex items-center gap-1 rounded-full bg-[#F6F5FF] px-3 py-1.5 text-[11px] font-semibold text-[#6B5CE7] transition hover:bg-[#EAE7FF]"
                    >
                      {locale === 'es' ? 'Ver las 6 salas' : 'See the 6 rooms'}
                      <ArrowRight className="h-3 w-3" />
                    </button>
                  )}

                  {m.role === 'assistant' && m.action === 'go_aliados' && (
                    <button
                      type="button"
                      onClick={() => onNavigate('aliados')}
                      className="mt-2.5 inline-flex items-center gap-1 rounded-full bg-[#F6F5FF] px-3 py-1.5 text-[11px] font-semibold text-[#6B5CE7] transition hover:bg-[#EAE7FF]"
                    >
                      {locale === 'es' ? 'Ir a postulaciones y aliados' : 'Go to apply & allies'}
                      <ArrowRight className="h-3 w-3" />
                    </button>
                  )}

                  {m.role === 'assistant' && m.action === 'open_official_channel' && (
                    <a
                      href={OFFICIAL.riwiUrl}
                      target="_blank"
                      rel="noreferrer"
                      className="mr-1.5 mt-2.5 inline-flex items-center gap-1 rounded-full bg-[#F6F5FF] px-3 py-1.5 text-[11px] font-semibold text-[#6B5CE7] transition hover:bg-[#EAE7FF]"
                    >
                      {locale === 'es' ? 'Ir al canal oficial' : 'Go to the official channel'}
                      <ExternalLink className="h-3 w-3" />
                    </a>
                  )}

                  {m.kind === 'error' && index === messages.length - 1 && (
                    <button
                      type="button"
                      onClick={() => void retryLast()}
                      disabled={blocked}
                      className="mt-2.5 inline-flex items-center gap-1 rounded-full border border-amber-300 bg-white px-3 py-1.5 text-[11px] font-semibold text-[#131A38] transition hover:bg-amber-100 disabled:cursor-not-allowed disabled:opacity-60"
                    >
                      <RotateCcw className="h-3 w-3" />
                      {locale === 'es' ? 'Reintentar' : 'Try again'}
                      {waitSeconds > 0 && ` (${waitSeconds} s)`}
                    </button>
                  )}
                </div>
              </div>
            ))}

            {loading && (
              <div className="flex justify-start">
                <div className="inline-flex items-center gap-1.5 rounded-2xl rounded-bl-sm border border-slate-200/80 bg-white px-3.5 py-2.5 text-xs text-[#64748B]">
                  <Sparkles className="h-3.5 w-3.5 animate-pulse text-[#6B5CE7]" />
                  {locale === 'es' ? 'Escribiendo…' : 'Typing…'}
                </div>
              </div>
            )}
          </div>

          {/* Chips de preguntas rápidas */}
          <div className="flex flex-wrap gap-1.5 border-t border-slate-100 bg-white px-3 py-2">
            {QUICK_CHIPS[locale].map((chip) => (
              <button
                key={chip.label}
                type="button"
                onClick={() => void sendMessage(chip.label, chip.isTour)}
                disabled={blocked}
                className={`rounded-full disabled:cursor-not-allowed disabled:opacity-50 px-2.5 py-1 text-[11px] font-medium transition ${
                  chip.isTour
                    ? 'bg-[#6B5CE7] text-white hover:bg-[#5B4CD6]'
                    : 'border border-slate-200 bg-[#F8FAFC] text-[#475569] hover:border-[#6B5CE7] hover:text-[#6B5CE7]'
                }`}
              >
                {chip.label}
              </button>
            ))}
          </div>

          {/* Input de mensaje */}
          <form
            onSubmit={(e) => {
              e.preventDefault();
              void sendMessage(input);
            }}
            className="flex items-center gap-2 border-t border-slate-100 bg-white px-3 py-2.5"
          >
            <input
              type="text"
              value={input}
              onChange={(e) => setInput(e.target.value)}
              maxLength={ASSISTANT_MAX_MESSAGE_CHARS}
              disabled={retryAt !== null}
              aria-label={locale === 'es' ? 'Tu pregunta' : 'Your question'}
              aria-describedby="riwi-assistant-notice"
              placeholder={
                retryAt !== null
                  ? locale === 'es'
                    ? `Espera ${waitSeconds} s…`
                    : `Wait ${waitSeconds} s…`
                  : locale === 'es'
                    ? 'Pregúntale a Riwito…'
                    : 'Ask Riwito…'
              }
              className="h-9 flex-1 rounded-full border border-slate-200 bg-[#F8FAFC] px-3.5 text-[13px] text-[#131A38] outline-none transition placeholder:text-slate-400 focus:border-[#6B5CE7] focus:bg-white focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#6B5CE7]"
            />
            <button
              type="submit"
              disabled={!input.trim() || blocked}
              aria-label={locale === 'es' ? 'Enviar mensaje' : 'Send message'}
              className="flex h-9 w-9 shrink-0 items-center justify-center rounded-full bg-[#6B5CE7] text-white transition hover:bg-[#5B4CD6] disabled:cursor-not-allowed disabled:opacity-40"
            >
              <Send className="h-4 w-4" />
            </button>
          </form>
          <div className="flex items-end justify-between gap-3 bg-white px-4 pb-2.5 text-[10px] leading-snug text-[#64748B]">
            <p id="riwi-assistant-notice">
              {locale === 'es'
                ? 'Un proveedor externo de IA procesa tus preguntas. No escribas datos personales.'
                : 'An external AI provider processes your questions. Do not write personal data.'}
            </p>
            <span className="shrink-0 tabular-nums">
              {input.length}/{ASSISTANT_MAX_MESSAGE_CHARS}
            </span>
          </div>
        </section>
      )}

      {/* Burbuja contextual proactiva */}
      {showContextualBubble && (
        <div className={`animate-fade-up relative max-w-[270px] rounded-2xl rounded-br-sm border border-[#6B5CE7]/20 bg-white p-3 pr-7 text-[12px] leading-snug text-[#131A38] shadow-xl ${activeSectionId === 'sedes' ? 'hidden md:block' : ''}`}>
          <button
            type="button"
            onClick={() => setDismissedSection(activeSectionId)}
            aria-label={locale === 'es' ? 'Ocultar sugerencia' : 'Dismiss suggestion'}
            className="absolute right-1.5 top-1.5 flex h-5 w-5 items-center justify-center rounded-full text-slate-400 transition hover:bg-slate-100 hover:text-slate-600"
          >
            <X className="h-3 w-3" />
          </button>
          <button
            type="button"
            onClick={() => setOpen(true)}
            className="text-left transition hover:text-[#6B5CE7]"
          >
            <span className="mb-1 flex items-center gap-1.5 text-[10px] font-bold tracking-wide text-[#6B5CE7] uppercase">
              <span className="animate-live-dot h-1.5 w-1.5 rounded-full bg-emerald-500" />
              {locale === 'es' ? 'IA en línea' : 'AI online'}
            </span>
            <span className="block font-medium">{contextualPrompt}</span>
          </button>
        </div>
      )}

      {/* Avatar flotante circular */}
      <button
        type="button"
        onClick={() => setOpen((prev) => !prev)}
        aria-expanded={open}
        aria-label={
          open
            ? locale === 'es'
              ? 'Minimizar asistente IA'
              : 'Minimize AI assistant'
            : locale === 'es'
              ? 'Abrir el chat con Riwito, asistente de IA'
              : 'Open the chat with Riwito, AI assistant'
        }
        className="group relative flex h-14 w-14 items-center justify-center rounded-full border-2 border-[#6B5CE7] bg-white shadow-lg transition duration-300 hover:scale-105 hover:shadow-[0_12px_30px_rgba(107,92,231,0.35)] sm:h-16 sm:w-16"
      >
        <div className="h-full w-full overflow-hidden rounded-full">
          <img
            src={`${import.meta.env.BASE_URL}icon-zorro-chatbot.png`}
            alt="Zorro Astronauta </Riwi>"
            className="w-full h-full object-contain"
          />
        </div>

        {/* Mini distintivo </Riwi> */}
        <span className="pointer-events-none absolute -bottom-1 left-1/2 -translate-x-1/2 whitespace-nowrap rounded-full bg-[#131A38] px-1.5 py-[1px] font-mono text-[8px] font-bold tracking-tight text-white shadow">
          &lt;/Riwi&gt;
        </span>

        {/* Indicador verde IA en línea */}
        <span
          title={locale === 'es' ? 'IA en línea' : 'AI online'}
          className="absolute -right-0.5 -top-0.5 flex h-4 w-4 items-center justify-center rounded-full bg-white shadow-xs"
        >
          <span className="animate-live-dot h-2.5 w-2.5 rounded-full bg-emerald-500" />
        </span>
      </button>
    </div>
  );
}
