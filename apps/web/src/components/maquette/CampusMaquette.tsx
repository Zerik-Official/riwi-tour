import { useEffect, useRef } from 'react';
import {
  Ban,
  BriefcaseMedical,
  DoorOpen,
  FireExtinguisher,
  Landmark,
  Minus,
  Moon,
  Play,
  Plus,
  RotateCcw,
  RotateCw,
  Sun,
  Sunrise,
  Sunset,
  UsersRound,
  type LucideIcon,
} from 'lucide-react';
import type { Locale } from '../../types/analytics';
import { AMBIENCES, type Ambience } from './ambience';
import { CAMPUS_ROOMS, type CampusFloor, type MaquetteLevel, type PlanPoint } from './campusPlan';
import { DRILL_GROUPS, SAFETY_POINTS, type SafetyKind } from './evacuationPlan';
import { JourneyCaption } from './JourneyCaption';
import { MAQUETTE_COPY } from './maquetteCopy';
import { StageSkeleton } from './MaquetteSkeleton';
import type { StageAnchor } from './MaquetteStage';
import { useMaquetteStage } from './useMaquetteStage';

const LEVELS: readonly MaquetteLevel[] = ['roof', 'upper', 'ground'];
const SAFETY_ICONS: Record<SafetyKind, LucideIcon> = {
  exit: DoorOpen,
  meeting: UsersRound,
  extinguisher: FireExtinguisher,
  'first-aid': BriefcaseMedical,
  closed: Ban,
  place: Landmark,
};
const AMBIENCE_ICONS: Record<Ambience, LucideIcon> = { dawn: Sunrise, day: Sun, sunset: Sunset, night: Moon };
const DRILL_SIZE = DRILL_GROUPS.reduce((total, group) => total + group.people, 0);
const ZOOM_STEP = 0.8;
const TURN_STEP = Math.PI / 4;

interface Pin {
  id: string;
  floor: CampusFloor;
  at: PlanPoint;
}

interface CampusMaquetteProps {
  locale: Locale;
  onEnterTour: () => void;
}

/** Interactive model of the campus: levels that come off, rooms and the evacuation routes with their drill. */
export default function CampusMaquette({ locale, onEnterTour }: CampusMaquetteProps) {
  const copy = MAQUETTE_COPY[locale];
  const {
    canvasRef, frameRef, stageRef, status, ambience, setAmbience, level, showLevel, roomId, enterRoom, leaveRoom,
    hasRoutes, toggleRoutes, drill, startDrill,
  } = useMaquetteStage();
  const layoutRef = useRef<HTMLDivElement>(null);
  const pinElements = useRef(new Map<string, HTMLElement>());

  const rooms = CAMPUS_ROOMS.filter((room) => room.floor === level);
  const signs = hasRoutes ? SAFETY_POINTS.filter((point) => point.floor === level) : [];
  const room = CAMPUS_ROOMS.find((candidate) => candidate.id === roomId);

  useEffect(() => {
    const pins: Pin[] = hasRoutes ? [...SAFETY_POINTS] : [...CAMPUS_ROOMS];
    const anchors = pins.flatMap<StageAnchor>(({ id, at, floor }) => {
      const element = pinElements.current.get(id);
      return element ? [{ id, element, at, floor }] : [];
    });
    stageRef.current?.setAnchors(anchors);
  }, [hasRoutes, level, locale, roomId, stageRef, status]);

  const isInside = roomId !== null;
  useEffect(() => {
    const section = layoutRef.current?.closest('section');
    if (!section) return;
    section.dataset.ambience = ambience;
    section.toggleAttribute('data-inside', isInside);
    if (isInside) window.scrollTo({ top: window.scrollY + section.getBoundingClientRect().top });
  }, [ambience, isInside, status]);

  const keepPin = (id: string) => (element: HTMLElement | null) => {
    if (element) pinElements.current.set(id, element);
    else pinElements.current.delete(id);
  };

  if (status === 'failed') {
    return (
      <div className="maquette-fallback">
        <p role="alert">{copy.failed}</p>
        <ul>
          {CAMPUS_ROOMS.map(({ id, name, description }) => (
            <li key={id}><strong>{name[locale]}</strong> {description[locale]}</li>
          ))}
        </ul>
      </div>
    );
  }

  return (
    <div ref={layoutRef} className="maquette-layout" data-level={level}>
      <div className="maquette-scene">
        <canvas ref={canvasRef} data-ready={status === 'ready'} role="img" aria-label={copy.stage} />
        {status === 'ready' && !isInside && (
          <div className="maquette-pins">
            {!hasRoutes && rooms.map(({ id, name }) => (
              <button
                key={id}
                ref={keepPin(id)}
                type="button"
                className="maquette-pin"
                onClick={() => enterRoom(id)}
              >
                {name[locale]}
              </button>
            ))}
            {signs.map(({ id, kind, label }) => {
              const Icon = SAFETY_ICONS[kind];
              return (
                <span key={id} ref={keepPin(id)} className="maquette-sign" data-kind={kind} role="img" aria-label={label[locale]} title={label[locale]}>
                  <Icon aria-hidden="true" />
                </span>
              );
            })}
          </div>
        )}
      </div>

      <div ref={frameRef} className="maquette-stage">
        {status === 'loading' && <StageSkeleton label={copy.loading} />}
        <div className="maquette-tools maquette-ambiences" role="group" aria-label={copy.ambienceLabel}>
          {AMBIENCES.map((option) => {
            const Icon = AMBIENCE_ICONS[option];
            const label = copy.ambiences[option];
            return (
              <button key={option} type="button" aria-label={label} title={label} aria-pressed={ambience === option} onClick={() => setAmbience(option)}>
                <Icon aria-hidden="true" />
              </button>
            );
          })}
        </div>
        <div className="maquette-tools maquette-camera">
          <button type="button" aria-label={copy.turn} title={copy.turn} onClick={() => stageRef.current?.turn(TURN_STEP)}><RotateCw aria-hidden="true" /></button>
          <button type="button" aria-label={copy.zoomIn} title={copy.zoomIn} onClick={() => stageRef.current?.zoom(ZOOM_STEP)}><Plus aria-hidden="true" /></button>
          <button type="button" aria-label={copy.zoomOut} title={copy.zoomOut} onClick={() => stageRef.current?.zoom(1 / ZOOM_STEP)}><Minus aria-hidden="true" /></button>
        </div>
      </div>

      <div className="maquette-panel">
        <div className="maquette-levels" role="group" aria-label={copy.levelsLabel}>
          {LEVELS.map((option) => (
            <button key={option} type="button" data-level={option} aria-pressed={level === option} onClick={() => showLevel(option)}>
              {copy.levels[option]}
            </button>
          ))}
        </div>

        <button type="button" className="maquette-switch" role="switch" aria-checked={hasRoutes} onClick={toggleRoutes} disabled={status !== 'ready'}>
          <span aria-hidden="true" />
          {copy.evacuation}
        </button>

        <div className="maquette-detail">
          {hasRoutes ? (
            <>
              <p>{copy.evacuationHint[level]}</p>
              <button type="button" className="maquette-action" onClick={startDrill}>
                {drill ? <RotateCcw aria-hidden="true" /> : <Play aria-hidden="true" />}
                {drill ? copy.restart : copy.start}
              </button>
              {drill && (
                <div className="maquette-progress">
                  <progress max={DRILL_SIZE} value={drill.outside} aria-label={copy.walking(drill.outside, DRILL_SIZE)} />
                  <span>{copy.walking(drill.outside, DRILL_SIZE)}</span>
                  <span role="status">{drill.isRunning ? '' : copy.finished}</span>
                </div>
              )}
              {signs.length > 0 && (
                <ul className="maquette-legend">
                  {[...new Map(signs.map((sign) => [sign.label.es, sign])).values()].map(({ id, kind, label }) => {
                    const Icon = SAFETY_ICONS[kind];
                    return (
                      <li key={id}>
                        <span className="maquette-sign" data-kind={kind}><Icon aria-hidden="true" /></span>
                        {label[locale]}
                      </li>
                    );
                  })}
                </ul>
              )}
              <p className="maquette-note">{copy.disclaimer}</p>
            </>
          ) : level === 'roof' ? (
            <button type="button" className="maquette-action" onClick={() => showLevel('upper')}>{copy.open}</button>
          ) : (
            <p>{copy.pickRoom}</p>
          )}
        </div>
      </div>

      {room && (
        <JourneyCaption
          room={room}
          locale={locale}
          onWalk={(stops) => stageRef.current?.walk(stops)}
          onGoTo={(id) => stageRef.current?.enterRoom(id)}
          onLeave={leaveRoom}
          onEnterTour={onEnterTour}
        />
      )}
    </div>
  );
}
