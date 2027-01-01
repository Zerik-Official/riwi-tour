/** Light of the model through the day. */
export type Ambience = 'dawn' | 'day' | 'sunset' | 'night';

export const AMBIENCES: readonly Ambience[] = ['dawn', 'day', 'sunset', 'night'];

/** First minute of the day of each light in Barranquilla, where the sun keeps almost the same hours all year. */
const STARTS: readonly [Ambience, number][] = [['dawn', 5 * 60 + 15], ['day', 7 * 60], ['sunset', 17 * 60], ['night', 18 * 60 + 30]];

const CAMPUS_CLOCK = new Intl.DateTimeFormat('en-GB', { timeZone: 'America/Bogota', hour: '2-digit', minute: '2-digit', hourCycle: 'h23' });

/** Light there is at the campus at `date`, whatever the time zone of the visitor. */
export function ambienceAt(date: Date): Ambience {
  const [hours, minutes] = CAMPUS_CLOCK.format(date).split(':').map(Number);
  const now = hours * 60 + minutes;
  return STARTS.reduce<Ambience>((current, [ambience, start]) => (start <= now ? ambience : current), 'night');
}

/** Colours and strength of every light of the scene. */
export interface AmbienceLook {
  sky: string;
  ground: string;
  skyStrength: number;
  sun: string;
  sunStrength: number;
  /** Place of the sun from the middle of the model, in metres. */
  sunFrom: readonly [number, number, number];
  /** Solid cut of the walls. */
  ink: string;
  /** Light of the lamps over the floors of the rooms. */
  rooms: string;
  roomsStrength: number;
  /** Light behind the panes of the facades. */
  windows: string;
  windowsStrength: number;
  /** Glow of lamps, screens and the sign. */
  litStrength: number;
}

export const LOOKS: Record<Ambience, AmbienceLook> = {
  dawn: {
    sky: '#ffe6ea', ground: '#a593d6', skyStrength: 1.5,
    sun: '#ffc79c', sunStrength: 2.4, sunFrom: [56, 30, 4],
    ink: '#3a2478', rooms: '#ffd9a8', roomsStrength: 0.12,
    windows: '#ffb45c', windowsStrength: 0.25, litStrength: 0.9,
  },
  day: {
    sky: '#f4f1ff', ground: '#9a8fd0', skyStrength: 1.9,
    sun: '#fff4e6', sunStrength: 2.5, sunFrom: [30, 62, -34],
    ink: '#2a2170', rooms: '#ffffff', roomsStrength: 0,
    windows: '#000000', windowsStrength: 0, litStrength: 0.45,
  },
  sunset: {
    sky: '#ffc4b8', ground: '#8a62c0', skyStrength: 1.25,
    sun: '#ff8a4a', sunStrength: 2.9, sunFrom: [22, 24, -54],
    ink: '#431f74', rooms: '#ffc98c', roomsStrength: 0.22,
    windows: '#ff9d4a', windowsStrength: 0.55, litStrength: 1.3,
  },
  night: {
    sky: '#8b90ff', ground: '#2b2270', skyStrength: 0.42,
    sun: '#9fb4ff', sunStrength: 0.5, sunFrom: [30, 62, -34],
    ink: '#8172ff', rooms: '#ffcf94', roomsStrength: 0.62,
    windows: '#ffb057', windowsStrength: 1.1, litStrength: 2.2,
  },
};
