import type { Locale } from '../../types/analytics';
import type { MaquetteLevel } from './campusPlan';
import type { Ambience } from './ambience';

interface MaquetteCopy {
  title: string;
  intro: string;
  levels: Record<MaquetteLevel, string>;
  levelsLabel: string;
  open: string;
  rooms: string;
  pickRoom: string;
  enterTour: string;
  leave: string;
  next: string;
  previous: string;
  journeyHint: string;
  journey: string;
  ambiences: Record<Ambience, string>;
  ambienceLabel: string;
  evacuation: string;
  evacuationHint: Record<MaquetteLevel, string>;
  start: string;
  restart: string;
  walking: (outside: number, total: number) => string;
  finished: string;
  disclaimer: string;
  zoomIn: string;
  zoomOut: string;
  turn: string;
  loading: string;
  failed: string;
  stage: string;
}

export const MAQUETTE_COPY: Record<Locale, MaquetteCopy> = {
  es: {
    title: 'Mira la sede desde arriba',
    intro: 'Haz clic para quitar el techo y entrar a las salas. Arrastra para girar.',
    levels: { roof: 'Techo', upper: 'Nivel 2', ground: 'Nivel 1' },
    levelsLabel: 'Parte del edificio que se muestra',
    open: 'Quitar el techo',
    rooms: 'Espacios de este nivel',
    pickRoom: 'Haz clic en una sala para entrar.',
    enterTour: 'Entrar al recorrido',
    leave: 'Volver a la maqueta',
    next: 'Siguiente espacio',
    previous: 'Espacio anterior',
    journeyHint: 'Desplázate para seguir caminando. Arrastra para mirar alrededor.',
    journey: 'Recorrido por dentro de la sede',
    ambiences: { dawn: 'Amanecer', day: 'Día', sunset: 'Atardecer', night: 'Noche' },
    ambienceLabel: 'Luz de la maqueta',
    evacuation: 'Rutas de evacuación',
    evacuationHint: {
      roof: 'Quita el techo para ver las rutas.',
      upper: 'Todo el nivel 2 sale por la escalera oriental, que baja al nivel 1.',
      ground: 'Por la Software Factory se cruza el patio hasta la Fábrica de Cultura. Por la puerta principal se sigue el andén hasta su entrada.',
    },
    start: 'Ver simulación',
    restart: 'Repetir simulación',
    walking: (outside, total) => `${outside} de ${total} personas afuera`,
    finished: 'Todos están afuera.',
    disclaimer: 'Animación ilustrativa. En una emergencia sigue la señalización y al personal de la sede.',
    zoomIn: 'Acercar',
    zoomOut: 'Alejar',
    turn: 'Girar la maqueta',
    loading: 'Cargando la maqueta',
    failed: 'Tu navegador no pudo mostrar la maqueta 3D. Estos son los espacios de la sede:',
    stage: 'Maqueta 3D de la sede de RIWI en Barranquilla',
  },
  en: {
    title: 'See the campus from above',
    intro: 'Click to take the roof off and go into the rooms. Drag to turn.',
    levels: { roof: 'Roof', upper: 'Level 2', ground: 'Level 1' },
    levelsLabel: 'Part of the building on show',
    open: 'Take the roof off',
    rooms: 'Spaces on this level',
    pickRoom: 'Click a room to go inside.',
    enterTour: 'Enter the tour',
    leave: 'Back to the model',
    next: 'Next space',
    previous: 'Previous space',
    journeyHint: 'Scroll to keep walking. Drag to look around.',
    journey: 'Walk inside the campus',
    ambiences: { dawn: 'Dawn', day: 'Day', sunset: 'Sunset', night: 'Night' },
    ambienceLabel: 'Light of the model',
    evacuation: 'Evacuation routes',
    evacuationHint: {
      roof: 'Take the roof off to see the routes.',
      upper: 'Everyone on level 2 leaves by the east stairs, which go down to level 1.',
      ground: 'From the Software Factory you cross the courtyard to the Fábrica de Cultura. From the main door you follow the sidewalk to its entrance.',
    },
    start: 'Watch the simulation',
    restart: 'Repeat the simulation',
    walking: (outside, total) => `${outside} of ${total} people outside`,
    finished: 'Everyone is outside.',
    disclaimer: 'Illustrative animation. In an emergency follow the signs and the campus staff.',
    zoomIn: 'Zoom in',
    zoomOut: 'Zoom out',
    turn: 'Turn the model',
    loading: 'Loading the model',
    failed: 'Your browser could not show the 3D model. These are the spaces of the campus:',
    stage: '3D model of the RIWI campus in Barranquilla',
  },
};
