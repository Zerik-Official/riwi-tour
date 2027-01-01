import { Vector3 } from 'three';
import type { MaquetteLevel, PlanPoint } from './campusPlan';
import { toWorld } from './planSpace';

export const OVERHEAD_FIELD_OF_VIEW = 24;
export const VIEW_DIRECTION = new Vector3(1, 0.95, -0.62).normalize();
const VIEW_MARGIN = 1.16;
const UP = new Vector3(0, 1, 0);

export type OverheadView = MaquetteLevel | 'evacuation';

/** Opposite corners of what has to be in sight on every view. */
const VIEWS: Record<OverheadView, readonly [PlanPoint, PlanPoint]> = {
  roof: [{ u: -6.5, v: -4.5, height: 0 }, { u: 59.5, v: 31.5, height: 7 }],
  upper: [{ u: -1, v: -1, height: 4 }, { u: 42, v: 30, height: 9 }],
  ground: [{ u: -7, v: -1, height: 0 }, { u: 18, v: 30, height: 4 }],
  evacuation: [{ u: -7, v: -1, height: 0 }, { u: 27, v: 43, height: 4 }],
};

/** Part of the canvas that is free for the model, as shares of its width and height. */
export interface FreeArea {
  width: number;
  height: number;
}

/** Where to look and from how far so the whole view is in the free area, seen along `direction`. */
export function fitView(view: OverheadView, direction: Vector3, aspect: number, free: FreeArea): { target: Vector3; distance: number } {
  const [near, far] = VIEWS[view].map((point) => toWorld(point, 0));
  const middle = near.clone().add(far).multiplyScalar(0.5);
  const right = new Vector3().crossVectors(UP, direction).normalize();
  const up = new Vector3().crossVectors(direction, right);
  const half = Math.tan((OVERHEAD_FIELD_OF_VIEW * Math.PI) / 360) / VIEW_MARGIN;
  const halfUp = half * free.height;
  const halfAcross = half * aspect * free.width;
  const sides: [Vector3, number][] = [[right, halfAcross], [right.clone().negate(), halfAcross], [up, halfUp], [up.clone().negate(), halfUp]];
  const corners = Array.from({ length: 8 }, (_, index) => new Vector3(
    (index & 1 ? near : far).x,
    (index & 2 ? near : far).y,
    (index & 4 ? near : far).z,
  ).sub(middle));
  const [toRight, toLeft, toTop, toBottom] = sides.map(([axis, reach]) => (
    Math.max(...corners.map((corner) => corner.dot(axis) / reach + corner.dot(direction)))
  ));
  const target = middle
    .addScaledVector(right, ((toRight - toLeft) / 2) * halfAcross)
    .addScaledVector(up, ((toTop - toBottom) / 2) * halfUp);
  return { target, distance: Math.max(toRight + toLeft, toTop + toBottom) / 2 };
}
