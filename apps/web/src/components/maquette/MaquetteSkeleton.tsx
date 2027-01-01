import { Skeleton, SkeletonView } from '../Skeleton';

type Corner = readonly [u: number, v: number, height: number];

/** Angle of the first view of the model, so its outline is where the building appears. */
const VIEW = { across: [0.527, -0.85], up: [0.533, 0.33, 0.779] } as const;
const ROOF = 8.6;
const FRAME = { margin: 1.16, corners: [-6.5, 59.5].flatMap((u) => [-4.5, 31.5].flatMap((v) => [0, 7].map((height): Corner => [u, v, height]))) };

const project = ([u, v, height]: Corner): [number, number] => [
  VIEW.across[0] * u + VIEW.across[1] * v,
  -(VIEW.up[0] * u + VIEW.up[1] * v + VIEW.up[2] * height),
];
const outline = (...corners: Corner[]) => corners.map((corner) => project(corner).map((value) => value.toFixed(2)).join(' ')).join(', ');

/** Facade between two corners, from one height to another. */
const wall = ([u0, v0]: readonly number[], [u1, v1]: readonly number[], low = 0, high = ROOF) =>
  outline([u0, v0, low], [u1, v1, low], [u1, v1, high], [u0, v0, high]);
const flat = (height: number, ...spots: readonly (readonly [number, number])[]) =>
  outline(...spots.map(([u, v]): Corner => [u, v, height]));

const WINDOWS = [1.5, 5.9].flatMap((low) => [
  ...Array.from({ length: 6 }, (_, index) => wall([0, 2.4 + index * 4.6], [0, 4.2 + index * 4.6], low, low + 2)),
  ...Array.from({ length: 11 }, (_, index) => wall([2.6 + index * 5, 0], [4.4 + index * 5, 0], low, low + 2)),
]);

const SHAPES: readonly { points: string; strength: number }[] = [
  { points: flat(0, [-13.6, -23.8], [59.5, -23.8], [59.5, 31.5], [-13.6, 31.5]), strength: 0.07 },
  { points: flat(0, [-2.2, -3.9], [59.5, -3.9], [59.5, 31.5], [-2.2, 31.5]), strength: 0.07 },
  { points: wall([0, 0], [0, 29.2]), strength: 0.16 },
  { points: wall([0, 0], [56.8, 0]), strength: 0.24 },
  { points: flat(ROOF, [0, 0], [56.8, 0], [56.8, 10.1], [10.6, 10.1], [10.6, 29.2], [0, 29.2]), strength: 0.32 },
  ...WINDOWS.map((points) => ({ points, strength: 0.12 })),
];

const VIEW_BOX = (() => {
  const spots = FRAME.corners.map(project);
  const [left, top] = [0, 1].map((axis) => Math.min(...spots.map((spot) => spot[axis])));
  const [width, height] = [0, 1].map((axis, index) => Math.max(...spots.map((spot) => spot[axis])) - [left, top][index]);
  const [wide, tall] = [width * FRAME.margin, height * FRAME.margin];
  return [left - (wide - width) / 2, top - (tall - height) / 2, wide, tall].map((value) => value.toFixed(2)).join(' ');
})();

/** Outline of the campus and its streets where the model is about to appear. */
export function StageSkeleton({ label }: { label: string }) {
  return (
    <SkeletonView label={label} className="maquette-skeleton">
      <svg viewBox={VIEW_BOX} aria-hidden="true">
        {SHAPES.map(({ points, strength }) => <polygon key={points} points={points} fill="currentColor" fillOpacity={strength} />)}
      </svg>
    </SkeletonView>
  );
}

/** The whole section before its code arrives: the outline of the campus and the controls beside it. */
export function MaquetteSkeleton({ label }: { label: string }) {
  return (
    <div className="maquette-layout">
      <div className="maquette-stage"><StageSkeleton label={label} /></div>
      <div className="maquette-panel" aria-hidden="true">
        <div className="maquette-levels">
          {['roof', 'upper', 'ground'].map((level) => <Skeleton key={level} height="2.75rem" />)}
        </div>
        <Skeleton width="12rem" height="1.5rem" className="maquette-skeleton-switch" />
        <Skeleton width="9.5rem" height="2.75rem" className="maquette-skeleton-action" />
      </div>
    </div>
  );
}
