import { Vector3 } from 'three';
import type { PlanPoint } from './campusPlan';

/** Corner of Calle 40 and Carrera 50 in the axes of the model. */
const CORNER = { x: -6, z: 11.5 };

/** Place of a point of the floor plan in the axes of the model; `fallbackHeight` is used when it has no height. */
export function toWorld(point: PlanPoint, fallbackHeight: number): Vector3 {
  return new Vector3(CORNER.x - point.u, point.height ?? fallbackHeight, CORNER.z + point.v);
}

/** Point of the floor plan under or over a place of the model. */
export function toPlan({ x, z }: Vector3): PlanPoint {
  return { u: CORNER.x - x, v: z - CORNER.z };
}
