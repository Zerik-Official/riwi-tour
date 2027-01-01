import { lazy, Suspense, useEffect, useRef, useState } from 'react';
import type { Locale } from '../../types/analytics';
import { MAQUETTE_COPY } from './maquetteCopy';
import { MaquetteSkeleton } from './MaquetteSkeleton';
import './campus-maquette.css';

const CampusMaquette = lazy(() => import('./CampusMaquette'));

/** How far from the screen the model starts to download. */
const PRELOAD_MARGIN = '500px 0px';

interface CampusMaquetteSectionProps {
  id: string;
  locale: Locale;
  onEnterTour: () => void;
}

/** Section with the model of the campus, whose code and file download only when the visitor comes near. */
export default function CampusMaquetteSection({ id, locale, onEnterTour }: CampusMaquetteSectionProps) {
  const copy = MAQUETTE_COPY[locale];
  const sectionRef = useRef<HTMLElement>(null);
  const [isNear, setIsNear] = useState(false);

  useEffect(() => {
    const section = sectionRef.current;
    if (!section) return;
    const observer = new IntersectionObserver(([entry]) => {
      if (!entry.isIntersecting) return;
      setIsNear(true);
      observer.disconnect();
    }, { rootMargin: PRELOAD_MARGIN });
    observer.observe(section);
    return () => observer.disconnect();
  }, []);

  const loading = <MaquetteSkeleton label={copy.loading} />;

  return (
    <section ref={sectionRef} id={id} className="riwi-section-maquette" aria-labelledby="maquette-title">
      <header className="maquette-header">
        <h2 id="maquette-title">{copy.title}</h2>
        <p>{copy.intro}</p>
      </header>
      {isNear ? (
        <Suspense fallback={loading}>
          <CampusMaquette locale={locale} onEnterTour={onEnterTour} />
        </Suspense>
      ) : loading}
    </section>
  );
}
