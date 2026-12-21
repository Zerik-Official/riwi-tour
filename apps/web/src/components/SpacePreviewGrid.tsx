import { ArrowRight, FlaskConical, Laptop, Settings, Users } from 'lucide-react';
import type { LucideIcon } from 'lucide-react';
import RevealSection from './RevealSection';
import { ROOMS, UI, type RoomContent } from '../data/riwiContent';
import type { Locale, RoomId } from '../types/analytics';

interface SpacePreview {
  artwork: string;
  icon: LucideIcon;
  roomId?: RoomId;
  title: Record<Locale, string>;
  description: Record<Locale, string>;
}

const SPACES: SpacePreview[] = [
  {
    artwork: 'building',
    icon: Users,
    roomId: 'fachada',
    title: { es: 'Fachada y Recepción', en: 'Facade and Reception' },
    description: {
      es: 'Conoce la sede, su fachada y nuestro punto de bienvenida.',
      en: 'Get to know the campus, its facade and our welcome desk.',
    },
  },
  {
    artwork: 'laptop',
    icon: Laptop,
    roomId: 'aula-desarrollo',
    title: { es: 'Sala de Desarrollo', en: 'Development Room' },
    description: {
      es: 'El espacio donde programamos, aprendemos inglés y fortalecemos nuestras habilidades digitales.',
      en: 'The space where we code, learn English and strengthen our digital skills.',
    },
  },
  {
    artwork: 'flask',
    icon: FlaskConical,
    title: { es: 'BeLabs', en: 'BeLabs' },
    description: {
      es: 'Nuestro laboratorio de innovación donde experimentamos, creamos y llevamos ideas a la práctica.',
      en: 'Our innovation lab where we experiment, create and put ideas into practice.',
    },
  },
  {
    artwork: 'lounge',
    icon: Users,
    title: { es: 'Zonas Comunes', en: 'Common Areas' },
    description: {
      es: 'Espacios para compartir, descansar y conectar con la comunidad RIWI.',
      en: 'Spaces to spend time together, take a break and connect with the RIWI community.',
    },
  },
  {
    artwork: 'clipboard',
    icon: Settings,
    title: { es: 'Administración', en: 'Administration' },
    description: {
      es: 'Conoce el área administrativa y el equipo que acompaña tu experiencia en la sede.',
      en: 'Get to know the administrative area and the team supporting your campus experience.',
    },
  },
];

interface SpacePreviewGridProps {
  locale: Locale;
  onSelectRoom: (room: RoomContent | null) => void;
}

/** Presents campus spaces that open the shared tour consent flow. */
export default function SpacePreviewGrid({ locale, onSelectRoom }: SpacePreviewGridProps) {
  const label = UI[locale].spacesCta;

  return (
    <div className="riwi-spaces-grid">
      {SPACES.map(({ artwork, icon: Icon, roomId, title, description }, index) => {
        const headingId = `space-title-${artwork}`;
        const buttonId = `space-visit-${artwork}`;

        return (
          <RevealSection key={artwork} className="riwi-space-tile" delay={index * 55}>
            <article className={`riwi-room-card riwi-room-card-${artwork}`} aria-labelledby={headingId}>
              <header className="riwi-room-heading">
                <span className="riwi-room-icon" aria-hidden="true"><Icon /></span>
                <div>
                  <span className="riwi-room-number" aria-hidden="true">{String(index + 1).padStart(2, '0')}</span>
                  <h3 id={headingId} translate={artwork === 'flask' ? 'no' : undefined}>{title[locale]}</h3>
                </div>
              </header>
              <p>{description[locale]}</p>
              <button
                id={buttonId}
                type="button"
                className="riwi-room-visit"
                aria-labelledby={`${buttonId} ${headingId}`}
                onClick={() => onSelectRoom(ROOMS.find((room) => room.id === roomId) ?? null)}
              >
                {label}
                <ArrowRight aria-hidden="true" />
              </button>
              <img
                className="riwi-room-art"
                src={`${import.meta.env.BASE_URL}assets/spaces/${artwork}-natural.png`}
                alt=""
                width={512}
                height={512}
                loading="lazy"
                decoding="async"
              />
            </article>
          </RevealSection>
        );
      })}
    </div>
  );
}
