import { useEffect, useRef, type KeyboardEvent } from 'react';
import { ArrowLeft, ArrowRight, ChevronDown, ChevronUp } from 'lucide-react';
import type { Locale } from '../../types/analytics';
import { CAMPUS_ROOMS, type CampusRoom } from './campusPlan';
import { JOURNEY } from './journeyPlan';
import { MAQUETTE_COPY } from './maquetteCopy';

const STEPS: Record<string, number> = { ArrowDown: 1, ArrowRight: 1, PageDown: 1, ArrowUp: -1, ArrowLeft: -1, PageUp: -1 };
const ROOMS = JOURNEY.flatMap(({ roomId }) => CAMPUS_ROOMS.filter((room) => room.id === roomId));

interface JourneyCaptionProps {
  room: CampusRoom;
  locale: Locale;
  onWalk: (stops: number) => void;
  onGoTo: (roomId: string) => void;
  onLeave: () => void;
  onEnterTour: () => void;
}

/** What the page shows over the walk: the room the camera is in, the way out and the other rooms. */
export function JourneyCaption({ room, locale, onWalk, onGoTo, onLeave, onEnterTour }: JourneyCaptionProps) {
  const copy = MAQUETTE_COPY[locale];
  const regionRef = useRef<HTMLDivElement>(null);
  const stopsRef = useRef<HTMLOListElement>(null);

  useEffect(() => regionRef.current?.focus({ preventScroll: true }), []);

  useEffect(() => {
    const list = stopsRef.current;
    const current = list?.querySelector<HTMLElement>('[aria-current="true"]');
    if (!list || !current) return;
    const middle = current.getBoundingClientRect().left - list.getBoundingClientRect().left + current.offsetWidth / 2;
    list.scrollBy({ left: middle - list.clientWidth / 2, behavior: 'smooth' });
  }, [room.id]);

  const handleKey = (event: KeyboardEvent) => {
    const step = STEPS[event.key];
    if (event.key === 'Escape') onLeave();
    else if (step) onWalk(step);
    else return;
    event.preventDefault();
  };

  return (
    <div ref={regionRef} className="maquette-journey" role="region" aria-label={copy.journey} tabIndex={-1} onKeyDown={handleKey}>
      <button type="button" className="maquette-leave" onClick={onLeave}>
        <ArrowLeft aria-hidden="true" />
        {copy.leave}
      </button>

      <ol ref={stopsRef} className="maquette-stops">
        {ROOMS.map(({ id, name }) => (
          <li key={id}>
            <button type="button" aria-current={id === room.id} onClick={() => onGoTo(id)}>{name[locale]}</button>
          </li>
        ))}
      </ol>

      <div className="maquette-caption">
        <div key={room.id} className="maquette-caption-room" aria-live="polite">
          <h3>{room.name[locale]}</h3>
          <p>{room.description[locale]}</p>
        </div>
        <div className="maquette-caption-actions">
          <button type="button" className="maquette-step" aria-label={copy.previous} title={copy.previous} onClick={() => onWalk(-1)}><ChevronUp aria-hidden="true" /></button>
          <button type="button" className="maquette-step" aria-label={copy.next} title={copy.next} onClick={() => onWalk(1)}><ChevronDown aria-hidden="true" /></button>
          <button type="button" className="maquette-action" onClick={onEnterTour}>
            {copy.enterTour}
            <ArrowRight aria-hidden="true" />
          </button>
        </div>
        <p className="maquette-caption-hint">{copy.journeyHint}</p>
      </div>
    </div>
  );
}
