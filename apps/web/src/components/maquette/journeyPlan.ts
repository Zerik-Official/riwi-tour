import type { PlanPoint } from './campusPlan';

/** Place of the eyes of the visitor over each floor. */
const GROUND_EYES = 2.25;
const UPPER_EYES = 7.25;

export interface JourneyStop {
  roomId: string;
  /** Where the camera stands in the room and the point it looks at. */
  at: PlanPoint;
  look: PlanPoint;
  /** Way to the next stop through the real doors, corridors and stairs. */
  way: readonly PlanPoint[];
}

const at = (height: number) => (u: number, v: number): PlanPoint => ({ u, v, height });
const low = at(GROUND_EYES);
const high = at(UPPER_EYES);

const STAIRS_UP: readonly PlanPoint[] = [
  low(4.4, 16), low(5.5, 16), { u: 8.9, v: 16, height: 5.1 }, { u: 9.5, v: 15.8, height: 5.1 },
  { u: 9.5, v: 13.7, height: 5.1 }, { u: 9, v: 13.45, height: 5.1 }, high(6.1, 13.45),
];
const STAIRS_DOWN = [...STAIRS_UP].reverse();
const TO_CORRIDOR: readonly PlanPoint[] = [high(4.95, 9.6), high(9.2, 9.6), high(10.6, 8.75)];

/**
 * Walk through the whole campus, which ends where it starts: the last way leads back to the first stop, so the visitor can
 * keep scrolling for ever.
 */
export const JOURNEY: readonly JourneyStop[] = [
  {
    roomId: 'reception',
    at: low(1, 15.3),
    look: { u: 7.5, v: 14.2, height: 1.9 },
    way: [low(1.6, 14.2), low(3.7, 14.1), low(3.7, 12.6)],
  },
  {
    roomId: 'software-factory',
    at: low(3.1, 11.3),
    look: { u: 4.9, v: 3, height: 1.5 },
    way: [low(3.7, 12.6), low(3.67, 14.6), low(3.67, 16.8)],
  },
  {
    roomId: 'administration',
    at: low(3.9, 17.9),
    look: { u: 1.9, v: 23.5, height: 1.6 },
    way: [low(3.67, 16.8), low(3.7, 15.9), ...STAIRS_UP, high(4.9, 13.2)],
  },
  {
    roomId: 'lounge',
    at: high(4.5, 9.9),
    look: { u: 1.9, v: 16, height: 6.5 },
    way: [high(4.3, 13.4), high(4.05, 18), high(4.05, 20)],
  },
  {
    roomId: 'classroom-1',
    at: high(4, 21.1),
    look: { u: 6.6, v: 27.5, height: 6.5 },
    way: [high(4.05, 20), high(4.05, 18), high(4.5, 13.4), ...TO_CORRIDOR, high(32.95, 8.75), high(32.95, 7.6)],
  },
  {
    roomId: 'be-labs',
    at: high(33.2, 6.5),
    look: { u: 30.4, v: 2, height: 6.5 },
    way: [high(32.95, 7.6), high(32.95, 8.75), high(22.25, 8.75), high(22.25, 7.6)],
  },
  {
    roomId: 'classroom-3',
    at: high(22.2, 6.7),
    look: { u: 17, v: 2.6, height: 6.5 },
    way: [high(22.25, 7.6), high(22.25, 8.75), ...[...TO_CORRIDOR].reverse(), high(4.95, 8.55)],
  },
  {
    roomId: 'classroom-2',
    at: high(4.95, 7.6),
    look: { u: 7, v: 1.5, height: 6.5 },
    way: [high(4.95, 8.55), high(4.95, 12.9), ...STAIRS_DOWN, low(3.2, 15.8)],
  },
];
