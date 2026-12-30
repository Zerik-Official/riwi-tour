import { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import {
  ArrowRight,
  Box,
  Gamepad2,
  Handshake,
  MapPin,
  Play,
  CirclePlay,
  ShieldCheck,
} from 'lucide-react';
import HeroDecorations from '../components/HeroDecorations';
import './hero.css';
import Navbar from '../components/Navbar';
import ConsentModal from '../components/ConsentModal';
import GodotViewer from '../components/GodotViewer';
import SpacePreviewGrid from '../components/SpacePreviewGrid';
import AlliesCarousel from '../components/AlliesCarousel';
import RiwiColombiaSection from '../components/RiwiColombiaSection';
import RiwiLogo from '../components/RiwiLogo';
import ResumeDialog from '../components/ResumeDialog';
import RevealSection from '../components/RevealSection';
import RiwiAiAssistant, { type LandingSectionId } from '../components/RiwiAiAssistant';
import { useAutoSectionScroll } from '../hooks/useAutoSectionScroll';
import { readGraphicsQuality } from '../hooks/useGraphicsQuality';
import { OFFICIAL, PILLARS, UI, type RoomContent } from '../data/riwiContent';
import { type AnalyticsConsent, getAnalyticsConsent, saveAnalyticsConsent } from '../services/analyticsConsent';
import { getStoredUtm, trackEvent } from '../services/api';
import { isFirstVisit, markInside, markVisited, wasReloadedInside } from '../services/visitState';
import type { Locale } from '../types/analytics';

const FOX_IMG = '/assets/figma/riwi-fox-astronaut.png';

const TECH_ORBIT_BADGES = [
  {
    name: 'Next.js',
    src: 'https://cdn.jsdelivr.net/gh/devicons/devicon@latest/icons/nextjs/nextjs-original.svg',
    delay: '0s',
    duration: '4.4s',
  },
  {
    name: 'React',
    src: 'https://cdn.jsdelivr.net/gh/devicons/devicon@latest/icons/react/react-original.svg',
    delay: '0.7s',
    duration: '5.1s',
  },
  {
    name: 'TypeScript',
    src: 'https://cdn.jsdelivr.net/gh/devicons/devicon@latest/icons/typescript/typescript-original.svg',
    delay: '1.3s',
    duration: '4.7s',
  },
  {
    name: 'Node.js',
    src: 'https://cdn.simpleicons.org/nodedotjs/5FA04E',
    delay: '0.4s',
    duration: '4.9s',
    imgClass: 'h-8 w-8 sm:h-9 sm:w-9 object-contain drop-shadow-sm',
  },
  {
    name: 'Python',
    src: 'https://cdn.jsdelivr.net/gh/devicons/devicon@latest/icons/python/python-original.svg',
    delay: '1.0s',
    duration: '5.3s',
  },
  {
    name: 'GitHub',
    src: 'https://cdn.jsdelivr.net/gh/devicons/devicon@latest/icons/github/github-original.svg',
    delay: '1.6s',
    duration: '4.2s',
  },
] as const;

const PILLAR_IMAGES = { code: 'software-ai.png', globe: 'english.png', users: 'life-skills.png' } as const;

const SECTION_IDS: readonly (LandingSectionId | 'sedes')[] = [
  'inicio',
  'pilares',
  'sedes',
  'recorrido',
  'espacios',
  'aliados',
] as const;

const SECTION_TOOLTIPS: Record<Locale, readonly string[]> = {
  es: ['01 Inicio', '02 Pilares', '03 Sedes', '04 Recorrido', '05 Espacios', '06 Aliados'],
  en: ['01 Home', '02 Pillars', '03 Campuses', '04 3D Tour', '05 Spaces', '06 Allies'],
};

const SECTION_FRAME =
  'flex min-h-[100dvh] w-full flex-col justify-center px-4 py-14 sm:px-10 md:py-8 lg:px-[6vw]';

export default function HomePage() {
  const [locale, setLocale] = useState<Locale>('es');
  const [consent, setConsent] = useState(getAnalyticsConsent);
  const [viewerOpen, setViewerOpen] = useState(true);
  const [viewerExpanded, setViewerExpanded] = useState(isFirstVisit);
  const [consentMode, setConsentMode] = useState<'start' | 'manage' | null>(
    viewerExpanded && consent !== 'granted' ? 'start' : null,
  );
  const [resumeOpen, setResumeOpen] = useState(() => consent === 'granted' && wasReloadedInside());
  const [gameLoad, setGameLoad] = useState(0);
  const [pendingRoom, setPendingRoom] = useState<RoomContent | null>(null);

  const mainRef = useRef<HTMLElement>(null);
  const returnRef = useRef<HTMLButtonElement>(null);
  const wasExpanded = useRef(viewerExpanded);
  const loadedQuality = useRef(readGraphicsQuality());
  const tourStarted = useRef(false);

  const consentOpen = consentMode !== null;
  /** The game loads with the page, but the visitor only sees it after accepting the analytics. */
  const entered = viewerOpen && consent === 'granted';
  const utm = useMemo(() => getStoredUtm(), []);
  const t = UI[locale];
  const [partnersTitleStart, ...partnersTitleEnd] = t.partnersLabel.split(' ');
  const learnMoreLabel = locale === 'es' ? 'Conocer más' : 'Learn more';

  const { activeSection, scrollToSection } = useAutoSectionScroll(SECTION_IDS, {
    disabled: consentOpen || resumeOpen || viewerExpanded,
  });

  useEffect(() => {
    document.documentElement.lang = locale;
  }, [locale]);

  useEffect(markVisited, []);

  const inside = entered && (viewerExpanded || resumeOpen);
  useEffect(() => {
    markInside(inside);
    // Leaving the page inside the app is not a reload.
    return () => markInside(false);
  }, [inside]);

  useEffect(() => {
    if (!entered || !viewerExpanded || tourStarted.current) return;
    tourStarted.current = true;
    void trackEvent({
      type: 'tour_started',
      at: new Date().toISOString(),
      utm,
      roomId: pendingRoom?.id,
    });
  }, [entered, viewerExpanded, utm, pendingRoom]);

  useEffect(() => {
    if (wasExpanded.current && !viewerExpanded) {
      (returnRef.current ?? mainRef.current)?.focus({ preventScroll: true });
    }
    wasExpanded.current = viewerExpanded;
  }, [viewerExpanded]);

  const goToSection = scrollToSection;

  const enterExperience = () => {
    if (!viewerOpen) loadedQuality.current = readGraphicsQuality();
    setViewerOpen(true);
    setViewerExpanded(true);
  };

  const openConsent = (room: RoomContent | null) => {
    setPendingRoom(room);
    if (consent === 'granted') enterExperience();
    else setConsentMode('start');
  };

  const collapseViewer = useCallback(() => setViewerExpanded(false), []);

  const closeViewer = () => {
    tourStarted.current = false;
    setViewerExpanded(false);
    setViewerOpen(false);
  };

  const resumeExperience = () => {
    setResumeOpen(false);
    enterExperience();
  };

  const dismissResume = useCallback(() => {
    setResumeOpen(false);
    returnRef.current?.focus({ preventScroll: true });
  }, []);

  const dismissConsent = () => {
    if (consentMode === 'start') setViewerExpanded(false);
    setConsentMode(null);
  };

  const decideConsent = (decision: AnalyticsConsent) => {
    saveAnalyticsConsent(decision);
    setConsent(decision);
    setConsentMode(null);
    if (decision === 'denied') {
      closeViewer();
      return;
    }
    if (consentMode !== 'start') return;
    const chosenQuality = readGraphicsQuality();
    if (viewerOpen && chosenQuality !== loadedQuality.current) {
      // The game already loaded with another quality, so it starts again before the visitor enters.
      loadedQuality.current = chosenQuality;
      setGameLoad((load) => load + 1);
    }
    enterExperience();
  };

  const stats = [
    { value: '100%', label: t.stat1Label },
    { value: '3', label: t.stat2Label },
    { value: '∞', label: t.stat3Label },
  ];

  return (
    <>
      <Navbar
        locale={locale}
        onLocaleChange={setLocale}
        onStartTour={() => openConsent(null)}
        onNavigate={goToSection}
      />

      <main ref={mainRef} tabIndex={-1} className="riwi-public-main w-full outline-none overflow-x-clip bg-[#f8f7ff] text-[#131A38]">
        {/* ================= 1 — HERO ================= */}
        <section
          id="inicio"
          className={`${SECTION_FRAME} riwi-hero border-b border-[#e8e2ff]`}
        >
          <RevealSection eager className="relative z-10 mx-auto w-full max-w-7xl">
            <div className="hero-layout">
              <div>
                <div className="inline-flex items-center gap-1.5 text-xs sm:text-sm font-medium text-[#131A38]">
                  <MapPin className="w-4 h-4 text-[#3B32A0] shrink-0" strokeWidth={1.75} aria-hidden="true" />
                  <span>
                    {locale === 'es'
                      ? 'Sede Barranquilla · Calle 40 #46-223'
                      : 'Barranquilla Campus · Calle 40 #46-223'}
                  </span>
                </div>

                <span className="mt-4 block text-[10px] font-semibold tracking-[1.6px] text-[#262D4D] sm:mt-6 sm:text-[11px] sm:tracking-[1.8px]">
                  {t.heroEyebrow}
                </span>
                <h1 className="mt-2 text-[34px] font-bold leading-[1.08] tracking-[-0.04em] text-[#131A38] sm:mt-3 sm:text-[54px] lg:text-[clamp(44px,4.5vw,66px)]">
                  <span className="flex flex-wrap items-center gap-x-3 gap-y-2">
                    {t.heroTitle && <span>{t.heroTitle}</span>}
                    <RiwiLogo variant="ink" className="h-10 w-auto shrink-0 object-contain sm:h-12 md:h-14" />
                    <em className="not-italic text-[#9B72F2]">{t.heroTitleAccent}</em>
                  </span>
                </h1>

                <p className="mt-3 max-w-[520px] text-[13px] leading-relaxed text-[#3B455E] sm:mt-4 sm:text-[15px]">
                  {t.heroPara}
                </p>

                <div className="mt-7 flex flex-wrap gap-2.5 sm:gap-3">
                  <button
                    type="button"
                    onClick={() => openConsent(null)}
                    className="riwi-primary-hero inline-flex min-h-[46px] items-center gap-2 rounded-full px-5 text-[13px] font-semibold transition-[background-color,box-shadow,transform] duration-200 sm:min-h-[48px] sm:px-6 sm:text-[14px]"
                  >
                    <Play strokeWidth={1.5} className="h-4 w-4" aria-hidden="true" />
                    {t.ctaStart}
                    <ArrowRight strokeWidth={1.5} className="h-4 w-4" aria-hidden="true" />
                  </button>
                  <button
                    type="button"
                    onClick={() => goToSection('espacios')}
                    className="riwi-secondary-hero inline-flex min-h-[46px] items-center gap-2 rounded-full border px-5 text-[13px] font-semibold transition-[border-color,background-color,color] duration-200 sm:min-h-[48px] sm:px-6 sm:text-[14px]"
                  >
                    {t.heroExplore}
                    <ArrowRight strokeWidth={1.5} className="h-4 w-4" aria-hidden="true" />
                  </button>
                </div>

                <p className="mt-4 flex items-center gap-1.5 text-[11px] font-medium text-[#3B455E]">
                  <ShieldCheck strokeWidth={1.5} className="h-4 w-4 shrink-0 text-[#3B32A0]" aria-hidden="true" />
                  {locale === 'es'
                    ? 'Datos anónimos · Ley 1581 de 2012'
                    : 'Anonymous data · Law 1581 of 2012'}
                </p>
              </div>

              <div className="hero-scene">
                <HeroDecorations locale={locale} />
                {TECH_ORBIT_BADGES.map((badge) => (
                  <div
                    key={badge.name}
                    title={badge.name}
                    className="hero-tech-icon" data-tech={badge.name}
                  >
                    <div
                      className="animate-float-badge"
                      style={{
                        animationDelay: badge.delay,
                        animationDuration: badge.duration,
                      }}
                    >
                      <div className="riwi-hero-badge flex h-12 w-12 items-center justify-center rounded-2xl border p-2.5 backdrop-blur-md transition-transform duration-300 hover:-translate-y-1 hover:scale-110 sm:h-14 sm:w-14">
                        <img
                          src={badge.src}
                          alt={badge.name}
                          width={40}
                          height={40}
                          className={
                            'imgClass' in badge
                              ? badge.imgClass
                              : 'h-full w-full object-contain drop-shadow-sm'
                          }
                        />
                      </div>
                    </div>
                  </div>
                ))}

                {/* Zorro Astronauta integrado al fondo */}
                <img
                  src={FOX_IMG}
                  alt={
                    locale === 'es'
                      ? 'Zorro Astronauta de RIWI con bandera de Colombia'
                      : 'RIWI Astronaut Fox with Colombian flag'
                  }
                  className="hero-riwito" width={2048} height={2048}
                />

                {/* Píldora flotante interactiva sobre la base */}
                <button
                  type="button"
                  onClick={() => openConsent(null)}
                  className="hero-guide z-20 mx-auto flex max-w-fit cursor-pointer items-center gap-2.5 rounded-2xl border border-[#DDD4FF] bg-[#EAE4FF]/95 px-4 py-2.5 shadow-[0_10px_24px_-14px_rgba(59,50,160,0.28)] backdrop-blur-md transition-[transform,border-color,background-color] hover:-translate-y-0.5 hover:border-[#C5B3FF] hover:bg-[#E4DCFF]"
                >
                  <span className="flex h-7 w-7 shrink-0 items-center justify-center rounded-lg bg-[#F7F4FF] text-[#6B5CE7]">
                    <Play strokeWidth={1.75} className="h-3.5 w-3.5 fill-current" aria-hidden="true" />
                  </span>
                  <span className="whitespace-nowrap text-[12px] font-semibold text-[#131A38] sm:text-[13px]">
                    {locale === 'es'
                      ? 'Riwito te guía · Conoce la sede en 4 a 6 minutos'
                      : 'Riwito guides you · Discover the campus in 4 to 6 minutes'}
                  </span>
                </button>
              </div>
            </div>
          </RevealSection>
        </section>

        {/* ================= 2 — LO QUE NOS MUEVE / 3 PILARES ================= */}
        <section
          id="pilares"
          className={`${SECTION_FRAME} riwi-section-pilares border-b border-[#dcd5ff]`}
        >
          <div className="mx-auto grid w-full max-w-6xl grid-cols-1 items-center gap-8 lg:grid-cols-12 lg:gap-12">
            <RevealSection className="lg:col-span-5">
              <span className="inline-flex items-center gap-2 rounded-full bg-[#F6F5FF] px-3.5 py-1 text-xs font-bold tracking-wider text-[#6B5CE7] uppercase">
                <span className="h-2 w-2 rounded-full bg-[#6B5CE7]" aria-hidden="true" />
                {t.introKicker}
              </span>
              <h2 className="mt-3 text-3xl font-extrabold leading-[1.1] tracking-tight text-[#131A38] sm:text-4xl lg:text-[42px]">
                {t.introTitle}
              </h2>
              <p className="mt-3 text-sm leading-relaxed text-[#475569] sm:text-base">
                {t.introText}
              </p>

              <div className="mt-6 grid grid-cols-3 divide-x divide-slate-200 border-t border-slate-200/80 pt-5">
                {stats.map((stat, idx) => (
                  <div
                    key={stat.label}
                    className={idx === 0 ? 'pr-3' : idx === 1 ? 'px-3' : 'pl-3'}
                  >
                    <strong className="block text-2xl font-extrabold text-[#6B5CE7] sm:text-3xl">
                      {stat.value}
                    </strong>
                    <span className="mt-1 block text-xs leading-snug text-[#475569]">
                      {stat.label}
                    </span>
                  </div>
                ))}
              </div>
            </RevealSection>

            <div className="riwi-pillar-panel lg:col-span-7">
              {PILLARS.map((pillar, i) => {
                return (
                  <RevealSection
                    key={pillar.title.es}
                    delay={i * 90}
                    className="riwi-pillar-card"
                  >
                    <div className="riwi-pillar-card-content">
                      <div className="riwi-pillar-art">
                        <img src={`${import.meta.env.BASE_URL}assets/pillars/${PILLAR_IMAGES[pillar.iconKey]}`} alt="" width={1536} height={1024} loading="lazy" decoding="async" />
                      </div>
                      <h3><span>0{i + 1}</span> {pillar.title[locale]}</h3>
                      <p>{pillar.description[locale]}</p>
                      <button
                        type="button"
                        onClick={() => goToSection('espacios')}
                        className="riwi-pillar-action"
                      >
                        {t.pillarsLink}
                        <ArrowRight strokeWidth={1.5} className="h-4 w-4" />
                      </button>
                    </div>
                  </RevealSection>
                );
              })}
            </div>
          </div>
        </section>

        <RiwiColombiaSection locale={locale} onStartTour={() => openConsent(null)} />

        {/* ================= 3 — ENTRA. EXPLORA. IMAGINA TU FUTURO. ================= */}
        <section id="recorrido" className="riwi-section-tour flex w-full flex-col justify-center px-4 sm:px-8">
          <RevealSection className="mx-auto w-full">
            <header className="text-center">
              <span className="riwi-tour-badge inline-flex items-center gap-2 rounded-full px-4 py-2 font-semibold">
                <CirclePlay aria-hidden="true" className="h-5 w-5 shrink-0" />
                {t.tourBadge} <span aria-hidden="true">·</span> {t.tourBadgeBold}
              </span>
              <h2 className="riwi-tour-title mt-4 font-extrabold">
                {t.tourTitleA}{' '}
                <em className="not-italic">{t.tourTitleEm}</em>
              </h2>
              <p className="riwi-tour-description mt-3">
                {locale === 'es'
                  ? 'Explora la sede desde adentro, sin instalar aplicaciones.'
                  : 'Explore the campus from the inside, no apps to install.'}
              </p>
            </header>
          </RevealSection>

          <div className="mx-auto w-full">
            <div className="riwi-tour-frame mx-auto">
              <div className="riwi-tour-chrome flex flex-wrap items-center justify-between gap-x-4 gap-y-2 px-3 py-2.5 sm:px-6 sm:py-3">
                <div className="flex min-w-0 items-center gap-2 sm:gap-4">
                  <div className="riwi-tour-dots flex shrink-0 items-center gap-1.5 sm:gap-2" aria-hidden="true">
                    <span />
                    <span />
                    <span />
                  </div>
                  <span className="text-xs font-bold sm:text-sm">
                    {locale === 'es'
                      ? 'Sede RIWI Barranquilla · Calle 40 #46-223'
                      : 'RIWI Barranquilla Campus · Calle 40 #46-223'}
                  </span>
                </div>
                <span translate="no" className="riwi-tour-engine inline-flex items-center gap-1.5 rounded-full px-2.5 py-1 text-[10px] font-bold sm:text-xs">
                  <Gamepad2 aria-hidden="true" className="h-4 w-4" />
                  GODOT WEB 3D
                </span>
              </div>

              <div className={`riwi-tour-stage${entered ? ' riwi-tour-stage--live' : ''}${viewerExpanded ? ' riwi-tour-stage--expanded' : ''}`}>
                {!entered && (
                  <>
                    <img
                      src={FOX_IMG}
                      width={2048}
                      height={2048}
                      alt={
                        locale === 'es'
                          ? 'Vista previa del recorrido 3D con el Zorro Astronauta'
                          : '3D tour preview with the Astronaut Fox'
                      }
                      className="riwi-tour-mascot"
                    />

                    <button
                      type="button"
                      onClick={() => openConsent(null)}
                      className="riwi-tour-button inline-flex min-h-12 max-w-full items-center justify-center gap-2 rounded-full bg-[#6B5CE7] px-5 py-3 text-sm font-semibold text-white transition-colors hover:bg-[#5B4CD6] sm:gap-4 sm:px-9 sm:text-lg"
                    >
                      <Play aria-hidden="true" strokeWidth={1.75} className="h-5 w-5 shrink-0 fill-current" />
                      {t.openTour3d}
                      <ArrowRight aria-hidden="true" strokeWidth={1.5} className="h-5 w-5 shrink-0" />
                    </button>
                  </>
                )}

                <GodotViewer
                  key={gameLoad}
                  entered={entered}
                  open={viewerOpen}
                  expanded={viewerExpanded}
                  locale={locale}
                  utm={utm}
                  onExpand={() => setViewerExpanded(true)}
                  onCollapse={collapseViewer}
                  onClose={closeViewer}
                />
              </div>

              <div className="riwi-tour-details">
                <div className="riwi-tour-footer flex items-center justify-between gap-3">
                  <div className="flex min-w-0 items-center gap-3">
                    <span className="riwi-tour-preview-icon grid h-10 w-10 shrink-0 place-items-center rounded-2xl sm:h-12 sm:w-12">
                      <Box aria-hidden="true" strokeWidth={1.75} className="h-6 w-6 sm:h-7 sm:w-7" />
                    </span>
                    <div>
                      <b className="block text-sm font-bold sm:text-base">
                        {locale === 'es' ? 'Vista previa del recorrido' : 'Tour preview'}
                      </b>
                      <small className="block text-xs text-[#475569] sm:text-sm">
                        6 {locale === 'es' ? 'espacios' : 'spaces'} · 4–6 min · Godot Web 3D
                      </small>
                    </div>
                  </div>
                  <div className="hidden shrink-0 items-center gap-1.5 md:flex">
                    {['W', 'A', 'S', 'D'].map((k) => (
                      <kbd key={k} className="riwi-tour-key grid h-9 w-9 place-items-center rounded-lg font-sans text-sm font-bold">
                        {k}
                      </kbd>
                    ))}
                  </div>
                </div>
              </div>
            </div>
          </div>
        </section>

        <section id="espacios" className="riwi-section-spaces" role="region" aria-labelledby="spaces-title">
          <RevealSection className="riwi-spaces-content mx-auto w-full">
            <header className="riwi-spaces-header">
              <h2 id="spaces-title">
                {locale === 'es' ? 'Los 5 espacios que conocerás ' : 'The 5 spaces you’ll explore '}
                <span>{locale === 'es' ? 'por dentro' : 'inside'}</span>
              </h2>
              <p>{t.spacesSubtitle}</p>
            </header>

            <SpacePreviewGrid locale={locale} onSelectRoom={openConsent} />
          </RevealSection>
        </section>

        <section id="aliados" className="riwi-section-allies" aria-labelledby="allies-title">
          <RevealSection className="mx-auto w-full max-w-6xl">
            <header className="riwi-allies-heading">
              <span className="riwi-allies-kicker" translate="no">
                <Handshake aria-hidden="true" />
                RIWI · BARRANQUILLA
              </span>
              <h2 id="allies-title">
                <span className={locale === 'en' ? 'riwi-allies-accent' : undefined}>{partnersTitleStart}</span>
                {' '}
                <span className={locale === 'es' ? 'riwi-allies-accent' : undefined}>{partnersTitleEnd.join(' ')}</span>
              </h2>
            </header>

            <AlliesCarousel className="mt-6 sm:mt-8" label={t.partnersLabel} />

            <div className="riwi-allies-cards">
              <a
                href={OFFICIAL.riwiUrl}
                target="_blank"
                rel="noopener noreferrer"
                onClick={() =>
                  void trackEvent({ type: 'cta_coder_clicked', at: new Date().toISOString(), utm })
                }
                className="riwi-allies-card riwi-cta-coder"
              >
                <img
                  className="riwi-allies-illustration"
                  src={`${import.meta.env.BASE_URL}assets/allies/laptop-natural.png`}
                  alt=""
                  width={512}
                  height={512}
                  loading="lazy"
                  decoding="async"
                />
                <div className="riwi-allies-card-content">
                  <h3>{t.ctaCoder}</h3>
                  <p>{t.ctaCoderText}</p>
                  <span className="riwi-allies-more" aria-hidden="true">
                    {learnMoreLabel}
                    <ArrowRight />
                  </span>
                </div>
              </a>

              <a
                href={OFFICIAL.riwiUrl}
                target="_blank"
                rel="noopener noreferrer"
                onClick={() =>
                  void trackEvent({
                    type: 'cta_business_clicked',
                    at: new Date().toISOString(),
                    utm,
                  })
                }
                className="riwi-allies-card riwi-cta-business"
              >
                <img
                  className="riwi-allies-illustration"
                  src={`${import.meta.env.BASE_URL}assets/allies/briefcase-natural.png`}
                  alt=""
                  width={512}
                  height={512}
                  loading="lazy"
                  decoding="async"
                />
                <div className="riwi-allies-card-content">
                  <h3>{t.ctaBusiness}</h3>
                  <p>{t.ctaBusinessText}</p>
                  <span className="riwi-allies-more" aria-hidden="true">
                    {learnMoreLabel}
                    <ArrowRight />
                  </span>
                </div>
              </a>
            </div>
          </RevealSection>
        </section>
      </main>

      {/* ================= FOOTER INSTITUCIONAL ================= */}
      <footer id="footer" className="riwi-public-footer w-full bg-[#131A38] pb-20 pt-8 text-white md:pb-8">
        <div className="riwi-footer-inner mx-auto w-full max-w-7xl px-5 sm:px-10 lg:px-[6vw]">
          <div className="riwi-footer-grid grid grid-cols-1 gap-x-7 gap-y-8 sm:grid-cols-2 lg:grid-cols-4">
            <div className="riwi-footer-brand">
              <RiwiLogo variant="white" />
              <p className="mt-4 max-w-[260px] text-[13px] leading-relaxed text-slate-300">
                {OFFICIAL.tagline}
              </p>
              <span className="mt-4 inline-flex rounded-full border border-white/15 bg-white/5 px-3 py-1 text-[11px] font-medium text-slate-200">
                {locale === 'es' ? 'Sede Barranquilla' : 'Barranquilla Campus'}
              </span>
            </div>

            <div>
              <h3 className="riwi-footer-heading text-xs font-bold uppercase tracking-[.12em] text-[#ded7ff]">
                {locale === 'es' ? 'Explora la Sede' : 'Explore the Campus'}
              </h3>
              <ul className="mt-4 space-y-2.5">
                {[
                  { id: 'inicio', label: locale === 'es' ? 'Inicio' : 'Home' },
                  { id: 'pilares', label: locale === 'es' ? 'Pilares' : 'Pillars' },
                  { id: 'recorrido', label: locale === 'es' ? 'Recorrido 3D' : '3D Tour' },
                  { id: 'espacios', label: locale === 'es' ? '5 espacios' : '5 spaces' },
                  { id: 'aliados', label: locale === 'es' ? 'Aliados' : 'Allies' },
                ].map((item) => (
                  <li key={item.id}>
                    <a
                      href={`#${item.id}`}
                      onClick={(e) => {
                        e.preventDefault();
                        goToSection(item.id);
                      }}
                      className="text-[13px] text-slate-300 transition hover:text-white"
                    >
                      {item.label}
                    </a>
                  </li>
                ))}
              </ul>
            </div>

            <div>
              <h3 className="riwi-footer-heading text-xs font-bold uppercase tracking-[.12em] text-[#ded7ff]">
                {locale === 'es' ? 'Conecta con RIWI' : 'Connect with RIWI'}
              </h3>
              <ul className="mt-4 space-y-3">
                <li>
                  <a
                    href={OFFICIAL.riwiUrl}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="group block"
                  >
                    <b className="block text-[13px] font-semibold text-white transition group-hover:text-[#AAA2FF]">
                      {t.ctaCoder}
                    </b>
                    <small className="block text-[11px] text-slate-400">
                      {locale === 'es' ? 'Becas 100% condonables' : '100% forgivable scholarships'}
                    </small>
                  </a>
                </li>
                <li>
                  <a
                    href={OFFICIAL.riwiUrl}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="group block"
                  >
                    <b className="block text-[13px] font-semibold text-white transition group-hover:text-[#AAA2FF]">
                      {t.ctaBusiness}
                    </b>
                    <small className="block text-[11px] text-slate-400">
                      {locale === 'es' ? 'Empresas' : 'Companies'}
                    </small>
                  </a>
                </li>
                <li>
                  <a
                    href={OFFICIAL.riwiUrl}
                    target="_blank"
                    rel="noopener noreferrer"
                    className="group block"
                  >
                    <b className="block text-[13px] font-semibold text-white transition group-hover:text-[#AAA2FF]">
                      Coworking
                    </b>
                    <small className="block text-[11px] text-slate-400">
                      {locale === 'es' ? 'Espacios en la sede' : 'Spaces on campus'}
                    </small>
                  </a>
                </li>
              </ul>
            </div>

            <div>
              <h3 className="riwi-footer-heading text-xs font-bold uppercase tracking-[.12em] text-[#ded7ff]">
                {locale === 'es' ? 'Ubicación y Legal' : 'Location & Legal'}
              </h3>
              <address className="riwi-footer-address mt-4 flex items-start gap-2 text-[13px] not-italic leading-relaxed text-slate-300">
                <MapPin aria-hidden="true" className="mt-0.5 h-4 w-4 shrink-0 text-[#bdb1ff]" />
                Calle 40 #46-223, Barranquilla, Atlántico
              </address>
              <div className="mt-3 flex flex-col items-start gap-2">
                <a
                  href={OFFICIAL.dataPolicyUrl}
                  target="_blank"
                  rel="noopener noreferrer"
                  className="text-[12px] leading-relaxed text-slate-300 underline-offset-4 transition hover:text-white hover:underline"
                >
                  {locale === 'es'
                    ? 'Política de Tratamiento de Datos (Ley 1581 de 2012)'
                    : 'Data Processing Policy (Law 1581 of 2012)'}
                </a>
                <button
                  type="button"
                  onClick={() => setConsentMode('manage')}
                  className="text-[12px] text-slate-300 transition hover:text-white"
                >
                  {t.footerConsent}
                </button>
                <Link
                  to="/admin"
                  className="inline-flex items-center gap-1.5 text-[12px] text-slate-400 transition hover:text-white"
                >
                  {locale === 'es' ? 'Panel interno /admin' : 'Internal panel /admin'}
                  <ArrowRight strokeWidth={1.5} className="h-3.5 w-3.5" />
                </Link>
              </div>
            </div>
          </div>

          <div className="riwi-footer-bottom mt-8 flex flex-col justify-between gap-2 border-t border-white/15 pt-5 text-xs text-slate-300 sm:flex-row">
            <span>© 2026 RIWI. {locale === 'es' ? 'Todos los derechos reservados.' : 'All rights reserved.'}</span>
            <span>{locale === 'es' ? 'Experiencia Inmersiva Web 3D' : 'Immersive 3D Web Experience'}</span>
          </div>
        </div>
      </footer>

      {/* Indicador de Navegación Lateral (5 Floating Dots) */}
      <nav
        aria-label="Navegación por secciones"
        className="riwi-section-nav fixed right-6 top-1/2 z-30 hidden -translate-y-1/2 flex-col gap-3.5 md:flex"
      >
        {SECTION_IDS.map((id, i) => (
          <div key={id} className="group relative flex items-center justify-end">
            <span className="pointer-events-none absolute right-full mr-3 whitespace-nowrap rounded-lg bg-[#131A38] px-2.5 py-1 text-[11px] font-medium text-white opacity-0 shadow-md transition-opacity duration-200 group-hover:opacity-100">
              {SECTION_TOOLTIPS[locale][i]}
            </span>
            <button
              type="button"
              onClick={() => goToSection(id)}
              aria-label={SECTION_TOOLTIPS[locale][i]}
              aria-current={activeSection === i ? 'step' : undefined}
              className={
                activeSection === i
                  ? 'h-6 w-2 cursor-pointer rounded-full bg-[#6B5CE7] transition-[height,background-color] duration-300'
                  : 'h-2 w-2 cursor-pointer rounded-full bg-slate-300 transition-[height,background-color] hover:bg-[#6B5CE7]/50'
              }
            />
          </div>
        ))}
      </nav>

      {/* Salto rápido en móvil (< 768px) */}
      <nav
        aria-label="Salto rápido entre secciones"
        className="riwi-section-nav fixed inset-x-0 bottom-0 z-30 flex items-center justify-center gap-1 border-t border-slate-200 bg-white/95 px-2 py-2 backdrop-blur md:hidden"
      >
        {SECTION_IDS.map((id, i) => (
          <button
            key={id}
            type="button"
            onClick={() => goToSection(id)}
            aria-current={activeSection === i ? 'step' : undefined}
            className={`rounded-full px-2.5 py-1.5 text-[11px] font-semibold transition ${
              activeSection === i ? 'bg-[#6B5CE7] text-white' : 'text-[#475569]'
            }`}
          >
            {['Inicio', 'Pilares', locale === 'es' ? 'Sedes' : 'Campuses', '3D', 'Espacios', 'Aliados'][i]}
          </button>
        ))}
      </nav>

      {entered && !viewerExpanded && (
        <button
          ref={returnRef}
          type="button"
          onClick={() => openConsent(null)}
          className="fixed bottom-16 left-4 z-40 inline-flex min-h-[48px] items-center gap-2 rounded-full bg-[#6b5cff] px-5 text-[14px] font-bold text-white shadow-[0_10px_24px_rgba(107,92,255,0.45)] transition hover:bg-[#5849eb] focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-[#6b5cff] md:bottom-5 md:left-5"
        >
          <Gamepad2 aria-hidden="true" className="h-5 w-5" />
          {t.hudReturn}
        </button>
      )}

      <RiwiAiAssistant
        activeSectionId={SECTION_IDS[activeSection] ?? 'inicio'}
        locale={locale}
        hidden={viewerExpanded}
        onStartTour={() => openConsent(null)}
        onNavigate={goToSection}
      />

      <ResumeDialog open={resumeOpen} locale={locale} onResume={resumeExperience} onDismiss={dismissResume} />

      <ConsentModal
        open={consentOpen}
        mode={consentMode ?? 'start'}
        consent={consent}
        locale={locale}
        onClose={dismissConsent}
        onDecide={decideConsent}
      />
    </>
  );
}
