import { useEffect, useMemo, useRef, useState } from 'react';
import { ArrowRight, BriefcaseBusiness, Bug, Code2, Flag, Maximize2, PanelTop, RotateCw, Settings2, X } from 'lucide-react';
import QualitySelector from './QualitySelector';
import RiwiLogo from './RiwiLogo';
import { OFFICIAL, UI } from '../data/riwiContent';
import { type GraphicsQuality, useGraphicsQuality } from '../hooks/useGraphicsQuality';
import { useExperienceBridge } from '../hooks/useExperienceBridge';
import { useMediaQuery } from '../hooks/useMediaQuery';
import { buildGodotUrl, trackEvent } from '../services/api';
import type { Locale, UtmParams } from '../types/analytics';

interface GodotViewerProps {
  /** Whether the game is loaded. It loads with the page, before the visitor enters. */
  open: boolean;
  /** Whether the experience fills the screen. Otherwise it stays inside the tour frame. */
  expanded: boolean;
  locale: Locale;
  utm: UtmParams;
  /** Whether the visitor accepted the analytics, which is required to enter. Until then the game only loads. */
  entered: boolean;
  /** Called to fill the screen again after the experience was collapsed. */
  onExpand: () => void;
  /** Called to return to the page while the game keeps running. */
  onCollapse: () => void;
  /** Called to leave the experience and unload the game. */
  onClose: () => void;
}

const FOX_IMG = '/assets/figma/riwi-fox-astronaut.png';

/** Shows the debug button, which toggles the developer overlay of the game. Set by the deploys of `dev`. */
const DEBUG_TOOLS = import.meta.env.VITE_DEBUG_TOOLS === 'true';

/** Message the game listens to in order to toggle its developer overlay. */
const TOGGLE_DEBUG_MESSAGE = { type: 'riwi:toggle-debug' } as const;

const SAFE_AREA = {
  paddingTop: 'env(safe-area-inset-top)',
  paddingLeft: 'env(safe-area-inset-left)',
  paddingRight: 'env(safe-area-inset-right)',
} as const;

/** Keeps a menu of the game, which cannot see the notch of the phone, out from under it. */
const SIDE_SAFE_AREA = {
  paddingLeft: SAFE_AREA.paddingLeft,
  paddingRight: SAFE_AREA.paddingRight,
} as const;

type LockableOrientation = ScreenOrientation & { lock?: (orientation: 'landscape') => Promise<void> };

/** Asks the browser to keep the screen in landscape. It is ignored where the browser does not allow it. */
function lockLandscape(): void {
  const orientation = screen.orientation as LockableOrientation | undefined;
  orientation?.lock?.('landscape')?.catch(() => undefined);
}

/** Releases the orientation requested by {@link lockLandscape}. */
function unlockOrientation(): void {
  screen.orientation?.unlock?.();
}

/**
 * 3D experience of the campus, shown inside the tour frame of the landing page
 * and expandable to the full screen.
 *
 * The game runs in a single `<iframe>` served from `public/godot/`. Expanding and
 * collapsing only change the classes of its wrapper, so the iframe is never
 * remounted and the game keeps its state. Expanding also asks the browser for real
 * fullscreen, and leaving fullscreen collapses the experience. Browsers only allow it after
 * a click, so an experience that opens with the page fills the window instead.
 *
 * @remarks The wrapper must not have an ancestor with a CSS transform, because that
 * turns `position: fixed` into a position relative to the ancestor.
 */
export default function GodotViewer({
  open,
  expanded,
  locale,
  utm,
  entered,
  onExpand,
  onCollapse,
  onClose,
}: GodotViewerProps) {
  const [showConversion, setShowConversion] = useState(false);
  const [guideVisible, setGuideVisible] = useState(true);
  const [portraitAccepted, setPortraitAccepted] = useState(false);
  const [settingsOpen, setSettingsOpen] = useState(false);
  const { quality, setQuality, reload: reloadQuality } = useGraphicsQuality();
  const isTouch = useMediaQuery('(pointer: coarse)');
  const isPortrait = useMediaQuery('(orientation: portrait)');
  const isTouchRef = useRef(isTouch);
  const wrapperRef = useRef<HTMLDivElement>(null);
  const iframeRef = useRef<HTMLIFrameElement>(null);
  const inFullscreen = useRef(false);
  const onCollapseRef = useRef(onCollapse);
  const showConversionRef = useRef(showConversion);
  const settingsOpenRef = useRef(settingsOpen);
  const t = UI[locale];
  const src = useMemo(() => buildGodotUrl(utm), [utm]);
  const { menuOpen } = useExperienceBridge(iframeRef, {
    analytics: entered ? true : null,
    layout: expanded ? 'expanded' : 'collapsed',
    locale,
    onCollapseRequested: onCollapse,
  });

  useEffect(() => {
    onCollapseRef.current = onCollapse;
    showConversionRef.current = showConversion;
    settingsOpenRef.current = settingsOpen;
    isTouchRef.current = isTouch;
  });

  useEffect(() => {
    if (!expanded) {
      setPortraitAccepted(false);
      setSettingsOpen(false);
      return;
    }
    setGuideVisible(true);
    if (!isTouch) return;
    const timer = window.setTimeout(() => setGuideVisible(false), 7000);
    return () => window.clearTimeout(timer);
  }, [expanded, isTouch]);

  useEffect(() => {
    if (open) setShowConversion(false);
  }, [open]);

  useEffect(() => {
    if (!open || !expanded || !entered) return;

    document.body.style.overflow = 'hidden';
    const wrapper = wrapperRef.current;
    if (wrapper?.requestFullscreen) {
      wrapper.requestFullscreen().then(
        () => {
          inFullscreen.current = true;
          if (isTouchRef.current) lockLandscape();
        },
        () => {
          inFullscreen.current = false;
        },
      );
    }
    iframeRef.current?.focus();

    const onKey = (event: KeyboardEvent) => {
      if (event.key !== 'Escape') return;
      if (showConversionRef.current) setShowConversion(false);
      else if (settingsOpenRef.current) setSettingsOpen(false);
      else onCollapseRef.current();
    };
    const onFullscreenChange = () => {
      if (!document.fullscreenElement && inFullscreen.current) {
        inFullscreen.current = false;
        onCollapseRef.current();
      }
    };
    window.addEventListener('keydown', onKey);
    document.addEventListener('fullscreenchange', onFullscreenChange);

    return () => {
      window.removeEventListener('keydown', onKey);
      document.removeEventListener('fullscreenchange', onFullscreenChange);
      document.body.style.overflow = '';
      unlockOrientation();
      if (document.fullscreenElement && inFullscreen.current) {
        inFullscreen.current = false;
        void document.exitFullscreen();
      }
    };
  }, [open, expanded, entered]);

  if (!open) return null;

  const showHud = expanded && entered && !menuOpen;
  const showRotation = expanded && entered && isTouch && isPortrait && !portraitAccepted;

  const handleFinish = () => {
    void trackEvent({ type: 'tour_completed', at: new Date().toISOString(), utm });
    setShowConversion(true);
  };

  const toggleSettings = () => {
    if (!settingsOpen) reloadQuality();
    setSettingsOpen(!settingsOpen);
  };

  const changeQuality = (next: GraphicsQuality) => {
    setSettingsOpen(false);
    if (next === quality) return;
    setQuality(next);
    iframeRef.current?.contentWindow?.location.reload();
  };

  const toggleDebug = () => {
    setSettingsOpen(false);
    iframeRef.current?.contentWindow?.postMessage(TOGGLE_DEBUG_MESSAGE, window.location.origin);
    iframeRef.current?.focus();
  };

  const handleExit = () => {
    void trackEvent({ type: 'tour_exited', at: new Date().toISOString(), utm });
    onClose();
  };

  return (
    <div
      ref={wrapperRef}
      className={
        expanded
          ? 'fixed inset-0 z-[60] flex flex-col bg-[#171e4a]'
          : `absolute inset-0 z-10 flex flex-col bg-[#171e4a] ${entered ? '' : 'invisible'}`
      }
      style={expanded ? { height: '100dvh', ...(menuOpen && SIDE_SAFE_AREA) } : undefined}
      role={expanded && entered ? 'dialog' : 'region'}
      aria-modal={(expanded && entered) || undefined}
      aria-hidden={!entered || undefined}
      aria-label="Recorrido 3D RIWI Barranquilla"
    >
      {showHud && (
        <div className="pointer-events-none absolute inset-x-0 top-0 z-20" style={SAFE_AREA}>
          <div className={`flex items-start justify-between gap-2 ${isTouch ? 'p-2' : 'gap-3 p-4 sm:p-5'}`}>
            <div className="flex items-center gap-3">
              <span className="rounded-md bg-[#101521]/80 px-2 py-1.5 backdrop-blur-md">
                <RiwiLogo variant="white" className={isTouch ? 'h-5' : 'scale-[0.82] origin-left'} />
              </span>
              {!isTouch && (
                <span className="hidden items-center gap-2 rounded-md bg-[#101521]/70 px-2.5 py-2 text-[10px] font-bold tracking-[1px] text-white backdrop-blur-md sm:inline-flex">
                  <span className="animate-live-dot h-1.5 w-1.5 rounded-full bg-[#6b5cff] shadow-[0_0_8px_#6b5cff]" aria-hidden="true" />
                  {t.hudLive.toUpperCase()}
                </span>
              )}
            </div>

            <div className="pointer-events-auto flex items-center gap-2">
              {DEBUG_TOOLS && (
                <button
                  type="button"
                  onClick={toggleDebug}
                  aria-label={t.hudDebug}
                  className={`inline-flex items-center justify-center rounded-md border border-white/30 bg-[#101521]/70 text-white backdrop-blur-md transition hover:bg-[#101521]/90 ${
                    isTouch ? 'h-10 w-10' : 'h-11 w-11'
                  }`}
                >
                  <Bug className="h-4 w-4" />
                </button>
              )}
              <button
                type="button"
                onClick={toggleSettings}
                aria-label={t.hudQuality}
                aria-expanded={settingsOpen}
                className={`inline-flex items-center justify-center rounded-md border border-white/30 text-white backdrop-blur-md transition hover:bg-[#101521]/90 ${
                  settingsOpen ? 'bg-[#6b5cff]' : 'bg-[#101521]/70'
                } ${isTouch ? 'h-10 w-10' : 'h-11 w-11'}`}
              >
                <Settings2 className="h-4 w-4" />
              </button>
              <button
                type="button"
                onClick={handleFinish}
                aria-label={t.hudFinish}
                className={`inline-flex items-center justify-center gap-2 rounded-full bg-[#6b5cff] font-bold text-white shadow-[0_10px_24px_rgba(107,92,255,0.45)] transition hover:bg-[#5849eb] ${
                  isTouch ? 'h-10 w-10 text-[12px]' : 'min-h-[44px] px-4 text-[13px]'
                }`}
              >
                <Flag className="h-4 w-4" />
                {!isTouch && t.hudFinish}
              </button>
              <button
                type="button"
                onClick={onCollapse}
                aria-label={t.hudCollapse}
                className={`inline-flex items-center justify-center gap-1.5 rounded-md border border-white/30 bg-[#101521]/70 font-bold text-white backdrop-blur-md transition hover:bg-[#101521]/90 ${
                  isTouch ? 'h-10 w-10 text-[12px]' : 'min-h-[44px] px-3 text-[13px]'
                }`}
              >
                <PanelTop className="h-4 w-4" />
                {!isTouch && <span className="hidden sm:inline">{t.hudCollapse}</span>}
              </button>
            </div>
          </div>
        </div>
      )}

      {!expanded && (
        <div className="absolute right-3 top-3 z-20 flex items-center gap-2">
          <button
            type="button"
            onClick={onExpand}
            aria-label={t.hudExpand}
            className="inline-flex min-h-[44px] items-center gap-1.5 rounded-md border border-white/30 bg-[#101521]/70 px-3 text-[13px] font-bold text-white backdrop-blur-md transition hover:bg-[#101521]/90"
          >
            <Maximize2 className="h-4 w-4" />
            <span className="hidden sm:inline">{t.hudExpand}</span>
          </button>
          <button
            type="button"
            onClick={handleExit}
            aria-label={t.hudExit}
            className="inline-flex min-h-[44px] items-center gap-1.5 rounded-md border border-white/30 bg-[#101521]/70 px-3 text-[13px] font-bold text-white backdrop-blur-md transition hover:bg-[#101521]/90"
          >
            <X className="h-4 w-4" />
            <span className="hidden sm:inline">{t.hudExit}</span>
          </button>
        </div>
      )}

      <iframe
        ref={iframeRef}
        src={src}
        title="Experiencia Inmersiva 3D — Sede RIWI Barranquilla (Godot)"
        className="h-full w-full flex-1 border-0"
        allow="autoplay; fullscreen; gamepad; xr-spatial-tracking"
        allowFullScreen
        tabIndex={entered ? undefined : -1}
      />

      {showHud && settingsOpen && (
        <div
          className="animate-fade-up absolute z-30 w-[min(22rem,calc(100%-1rem))] rounded-2xl border border-white/20 bg-[#101521]/90 p-4 shadow-[0_18px_40px_rgba(0,0,0,0.4)] backdrop-blur-md"
          style={{
            top: isTouch ? 'calc(env(safe-area-inset-top) + 3.5rem)' : 'calc(env(safe-area-inset-top) + 5rem)',
            right: 'max(0.5rem, env(safe-area-inset-right))',
          }}
        >
          <QualitySelector value={quality} onChange={changeQuality} locale={locale} tone="dark" note={t.qualityReloadNote} />
        </div>
      )}

      {showHud && isTouch && guideVisible && !showRotation && !settingsOpen && (
        <div
          className="pointer-events-auto absolute z-20 flex max-w-[16rem] items-center gap-2 rounded-xl bg-white/95 p-2 shadow-[0_10px_30px_rgba(0,0,0,0.25)] backdrop-blur-md"
          style={{ top: 'calc(env(safe-area-inset-top) + 3.5rem)', left: 'max(0.5rem, env(safe-area-inset-left))' }}
        >
          <span className="h-9 w-9 shrink-0 overflow-hidden rounded-lg bg-[#e4ecff]">
            <img src={FOX_IMG} alt="" className="h-full w-full object-cover" />
          </span>
          <p className="min-w-0 text-[11px] leading-snug text-[#42464f]">{t.hudGuideTouch}</p>
          <button
            type="button"
            onClick={() => setGuideVisible(false)}
            aria-label={t.hudDismiss}
            className="grid h-7 w-7 shrink-0 place-items-center rounded-full text-[#697077] hover:bg-[#f1f3f5]"
          >
            <X className="h-4 w-4" />
          </button>
        </div>
      )}

      {showHud && !isTouch && (
        <div className="pointer-events-none absolute inset-x-0 bottom-0 z-20 flex items-end justify-between gap-3 p-4 sm:p-5">
          <div className="flex max-w-[400px] items-center gap-3 rounded-xl bg-white/95 p-3 shadow-[0_10px_30px_rgba(0,0,0,0.25)] backdrop-blur-md">
            <span className="h-[52px] w-[52px] shrink-0 overflow-hidden rounded-lg bg-[#e4ecff]">
              <img src={FOX_IMG} alt="" className="h-full w-full object-cover" />
            </span>
            <div className="min-w-0">
              <p className="text-[8px] font-extrabold tracking-[0.8px] text-[#6b5cff]">
                {t.hudLive.toUpperCase()}
              </p>
              <p className="truncate text-[13px] font-bold text-[#151821]">{t.welcomeTitle.replace('¡Hola, soy ', '').replace('!', '')}</p>
              <p className="text-[11px] leading-snug text-[#787c85]">{t.hudGuide}</p>
            </div>
          </div>

          <div className="hidden items-end gap-1 md:flex" aria-hidden="true">
            {['W', 'A', 'S', 'D'].map((k) => (
              <span
                key={k}
                className="grid h-7 w-7 place-items-center rounded border border-white/40 bg-[#111725]/75 text-[10px] font-bold text-white backdrop-blur-md"
              >
                {k}
              </span>
            ))}
            <span className="mb-1 ml-1.5 text-[8px] font-bold tracking-[1px] text-white/70">{t.wasdHint}</span>
          </div>
        </div>
      )}

      {showRotation && (
        <div className="absolute inset-0 z-40 flex flex-col items-center justify-center gap-5 bg-[#171e4a]/90 p-6 text-center text-white backdrop-blur-sm">
          <RotateCw className="h-12 w-12 text-[#b590ff]" aria-hidden="true" />
          <p className="max-w-xs text-base font-bold leading-snug">{t.hudRotate}</p>
          <button
            type="button"
            onClick={() => setPortraitAccepted(true)}
            className="min-h-[44px] rounded-full border border-white/40 px-5 text-sm font-bold text-white"
          >
            {t.hudRotateContinue}
          </button>
        </div>
      )}

      {expanded && showConversion && (
        <div className="absolute inset-0 z-30 flex items-end justify-center bg-[#171e4a]/60 p-0 backdrop-blur-sm sm:items-center sm:p-4">
          <div className="animate-fade-up max-h-[92dvh] w-full max-w-2xl overflow-y-auto rounded-t-[20px] border border-white/40 bg-white p-6 sm:rounded-[20px] sm:p-8">
            <div className="flex items-start justify-between gap-4">
              <span className="h-[52px] w-[52px] shrink-0 overflow-hidden rounded-xl bg-[#e4ecff]">
                <img src={FOX_IMG} alt="" className="h-full w-full object-cover" />
              </span>
              <button
                type="button"
                onClick={() => setShowConversion(false)}
                aria-label="Cerrar"
                className="flex min-h-[44px] min-w-[44px] items-center justify-center rounded-full text-[#697077] transition hover:bg-[#f8f9fa] hover:text-[#1d2125]"
              >
                <X className="h-5 w-5" />
              </button>
            </div>

            <h2 className="mt-4 text-xl font-bold leading-tight tracking-[-0.02em] text-[#1d2125] sm:text-2xl">
              {t.conversionTitle}
            </h2>
            <p className="mt-2 text-sm leading-relaxed text-[#697077]">{t.conversionSubtitle}</p>

            <div className="mt-6 grid gap-4 sm:grid-cols-2">
              <a
                href={OFFICIAL.riwiUrl}
                target="_blank"
                rel="noreferrer"
                onClick={() => void trackEvent({ type: 'cta_coder_clicked', at: new Date().toISOString(), utm })}
                className="group rounded-2xl bg-[#6b5cff] p-5 text-white shadow-[0_14px_34px_rgba(107,92,255,0.4)] transition hover:-translate-y-0.5 hover:bg-[#5849eb]"
              >
                <Code2 className="h-8 w-8" />
                <h3 className="mt-3 flex items-center gap-1.5 text-lg font-bold">
                  {t.ctaCoder}
                  <ArrowRight className="h-4 w-4 transition group-hover:translate-x-1" />
                </h3>
                <p className="mt-1.5 text-sm leading-relaxed text-white/85">{t.ctaCoderText}</p>
              </a>

              <a
                href={OFFICIAL.riwiUrl}
                target="_blank"
                rel="noreferrer"
                onClick={() => void trackEvent({ type: 'cta_business_clicked', at: new Date().toISOString(), utm })}
                className="group rounded-2xl border border-[#6b5cff]/40 bg-[#e1deff]/50 p-5 transition hover:-translate-y-0.5 hover:bg-[#e1deff]"
              >
                <BriefcaseBusiness className="h-8 w-8 text-[#6b5cff]" />
                <h3 className="mt-3 flex items-center gap-1.5 text-lg font-bold text-[#1d2125]">
                  {t.ctaBusiness}
                  <ArrowRight className="h-4 w-4 transition group-hover:translate-x-1" />
                </h3>
                <p className="mt-1.5 text-sm leading-relaxed text-[#697077]">{t.ctaBusinessText}</p>
              </a>
            </div>

            <button
              type="button"
              onClick={() => setShowConversion(false)}
              className="mt-4 min-h-[48px] w-full rounded-full border border-[#dee2e6] text-sm font-bold text-[#1d2125] transition hover:border-[#6b5cff] hover:text-[#6b5cff]"
            >
              {t.conversionContinue}
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
