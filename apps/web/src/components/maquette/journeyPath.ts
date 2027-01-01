import { CurvePath, LineCurve3, MathUtils, QuadraticBezierCurve3, Vector3 } from 'three';
import { JOURNEY } from './journeyPlan';
import { toWorld } from './planSpace';

const SAMPLES = 120;
/** Longest cut of a corner, in metres. It never leaves the way, so the camera does not cross a wall. */
const CORNER = 1.1;
/** How far ahead the visitor looks while walking, in metres. */
const LOOK_AHEAD = 2.4;
/** Share of each way spent turning from the view of a room and to the next one. */
const TURN_SHARE = 0.32;
const SMOOTHING_PASSES = 6;

/** Where the camera is and where it looks, with the angles in radians. */
export interface CameraPose {
  position: Vector3;
  yaw: number;
  pitch: number;
}

interface Way {
  curve: CurvePath<Vector3>;
  yaws: number[];
  pitches: number[];
}

const anglesTo = (from: Vector3, to: Vector3) => {
  const x = to.x - from.x;
  const z = to.z - from.z;
  return { yaw: Math.atan2(-x, -z), pitch: Math.atan2(to.y - from.y, Math.hypot(x, z)) };
};
const near = (angle: number, reference: number) => reference + MathUtils.euclideanModulo(angle - reference + Math.PI, Math.PI * 2) - Math.PI;
const ease = (share: number) => MathUtils.smoothstep(share, 0, 1);

const WAYS: readonly Way[] = JOURNEY.map((stop, index) => {
  const next = JOURNEY[(index + 1) % JOURNEY.length];
  const curve = roundedCurve([stop.at, ...stop.way, next.at].map((point) => toWorld(point, 0)));
  const first = anglesTo(toWorld(stop.at, 0), toWorld(stop.look, 0));
  const last = anglesTo(toWorld(next.at, 0), toWorld(next.look, 0));
  return { curve, ...turns(curve, first, last) };
});

export const JOURNEY_LENGTH = JOURNEY.length;

/** Pose at `progress`, where whole numbers are the stops; any number is valid because the walk is a loop. */
export function journeyPose(progress: number): CameraPose {
  const loop = MathUtils.euclideanModulo(progress, JOURNEY_LENGTH);
  const index = Math.floor(loop) % JOURNEY_LENGTH;
  const share = ease(loop - Math.floor(loop));
  const { curve, yaws, pitches } = WAYS[index];
  return { position: curve.getPointAt(share), yaw: sampleAt(yaws, share), pitch: sampleAt(pitches, share) };
}

function sampleAt(samples: number[], share: number): number {
  const place = share * (samples.length - 1);
  const index = Math.min(samples.length - 2, Math.floor(place));
  return MathUtils.lerp(samples[index], samples[index + 1], place - index);
}

/** Straight stretches joined by soft corners. */
function roundedCurve(points: Vector3[]): CurvePath<Vector3> {
  const path = new CurvePath<Vector3>();
  let from = points[0];
  points.slice(1, -1).forEach((corner, index) => {
    const before = points[index];
    const after = points[index + 2];
    const cut = Math.min(CORNER, before.distanceTo(corner) / 2, after.distanceTo(corner) / 2);
    const start = corner.clone().lerp(before, cut / Math.max(cut, before.distanceTo(corner)));
    const end = corner.clone().lerp(after, cut / Math.max(cut, after.distanceTo(corner)));
    path.add(new LineCurve3(from, start));
    path.add(new QuadraticBezierCurve3(start, corner, end));
    from = end;
  });
  path.add(new LineCurve3(from, points[points.length - 1]));
  path.arcLengthDivisions = 600;
  return path;
}

/** Direction of the eyes along a way: it leaves the view of a room, follows the steps and ends in the next view. */
function turns(curve: CurvePath<Vector3>, first: { yaw: number; pitch: number }, last: { yaw: number; pitch: number }) {
  const ahead = LOOK_AHEAD / curve.getLength();
  const yaws: number[] = [];
  const pitches: number[] = [];
  for (let index = 0; index <= SAMPLES; index += 1) {
    const share = Math.min(index / SAMPLES, 1 - ahead);
    const walk = anglesTo(curve.getPointAt(share), curve.getPointAt(share + ahead));
    yaws.push(near(walk.yaw, yaws[index - 1] ?? first.yaw));
    pitches.push(walk.pitch * 0.6);
  }
  const lastYaw = near(last.yaw, yaws[SAMPLES]);
  for (let index = 0; index <= SAMPLES; index += 1) {
    const share = index / SAMPLES;
    const leaving = 1 - ease(Math.min(1, share / TURN_SHARE));
    const arriving = ease(Math.max(0, (share - 1 + TURN_SHARE) / TURN_SHARE));
    yaws[index] = MathUtils.lerp(MathUtils.lerp(yaws[index], first.yaw, leaving), lastYaw, arriving);
    pitches[index] = MathUtils.lerp(MathUtils.lerp(pitches[index], first.pitch, leaving), last.pitch, arriving);
  }
  for (let pass = 0; pass < SMOOTHING_PASSES; pass += 1) {
    [yaws, pitches].forEach((values) => {
      const copy = [...values];
      for (let index = 1; index < SAMPLES; index += 1) values[index] = (copy[index - 1] + copy[index] * 2 + copy[index + 1]) / 4;
    });
  }
  return { yaws, pitches };
}
