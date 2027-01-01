import { BoxGeometry, ConeGeometry, CylinderGeometry, Group, Mesh, MeshStandardMaterial, Vector3 } from 'three';
import type { PlanPoint } from './campusPlan';
import { toWorld } from './planSpace';
import { buildCalle40Extension, buildStreetName, buildStreetPaint, CALLE_40, CARRERA_50 } from './streets';

const TREES: readonly PlanPoint[] = [
  { u: 15.6, v: 15 },
  { u: 14.8, v: 19.2 },
  { u: 16.4, v: 23.6 },
  { u: 24, v: 15.6 },
  { u: 36.4, v: 14 },
  { u: 7.4, v: -2.6 },
  { u: 17, v: -2.6 },
  { u: 26.4, v: -2.6 },
  { u: 38, v: -2.6 },
  { u: 47.6, v: -2.6 },
];

const ROAD = '#aaa1d8';
const SIDEWALK = '#ece8ff';
const SIDEWALK_TOP = 0.12;
/** Outer edges of the board: the far sidewalks of both streets, the end of the block and the Fábrica. */
const EDGE = { u0: -13.6, u1: 59.5, v0: -23.8, v1: 31.5, fabrica: 47 };

/** Block of the campus with its courtyard and trees, between Calle 40 and Carrera 50. */
export function buildGround(): Group {
  const ground = new Group();
  const { u0, u1, v0, v1 } = EDGE;
  ground.add(
    board(u0, u1, v0, v1, 0, 1.2, ROAD),
    board(CALLE_40.near, u1, CARRERA_50.near, v1, SIDEWALK_TOP, 0.3, SIDEWALK),
    board(u0, CALLE_40.far, CARRERA_50.near, v1, SIDEWALK_TOP, 0.3, SIDEWALK),
    board(u0, CALLE_40.far, v0, CARRERA_50.far, SIDEWALK_TOP, 0.3, SIDEWALK),
    board(CALLE_40.near, u1, v0, CARRERA_50.far, SIDEWALK_TOP, 0.3, SIDEWALK),
    board(10.6, 57.4, 10.2, 29.6, 0.34, 0.4, '#dcd5fb'),
    buildStreetPaint(v1, u1),
    buildStreetName('Calle 40', { u: (u0 + CALLE_40.far) / 2, v: 14 }, new Vector3(0, 0, -1), 2.6),
    buildStreetName('Carrera 50', { u: 24, v: (v0 + CARRERA_50.far) / 2 }, new Vector3(-1, 0, 0), 2.9),
    ...buildTrees(),
  );
  return ground;
}

/** Service areas of the ground floor that stay closed from above, as `u0, u1, v0, v1`. */
const CLOSED_AREAS = [
  [8.85, 10.15, 12.73, 16.67],
  [8.07, 10.15, 19.8, 24.85],
  [0.45, 10.15, 24.85, 28.75],
] as const;
const CLOSED_TOP = 2.98;

/** Roofs over the parts of the ground floor that are not for visitors, like the ones over the rest of the block. */
export function buildClosedAreas(): Group {
  const roofs = new Group();
  roofs.add(...CLOSED_AREAS.map(([u0, u1, v0, v1]) => board(u0, u1, v0, v1, CLOSED_TOP, CLOSED_TOP - 0.6, '#c8c0eb')));
  return roofs;
}

/** Calle 40 and the sidewalk further on, beside the Fábrica de Cultura, which are only on show with the evacuation routes. */
export function buildFabricaGround(): Group {
  const ground = new Group();
  const { u0, v1, fabrica } = EDGE;
  ground.add(
    board(u0, 48, v1, fabrica, 0, 1.2, ROAD),
    board(CALLE_40.near, 48, v1, fabrica, SIDEWALK_TOP, 0.3, SIDEWALK),
    board(u0, CALLE_40.far, v1, fabrica, SIDEWALK_TOP, 0.3, SIDEWALK),
    buildCalle40Extension(v1, fabrica),
  );
  return ground;
}

function board(u0: number, u1: number, v0: number, v1: number, top: number, depth: number, color: string): Mesh {
  const mesh = new Mesh(new BoxGeometry(u1 - u0, depth, v1 - v0), new MeshStandardMaterial({ color, roughness: 1 }));
  mesh.position.copy(toWorld({ u: (u0 + u1) / 2, v: (v0 + v1) / 2 }, top - depth / 2));
  mesh.receiveShadow = true;
  return mesh;
}

function buildTrees(): Group[] {
  const trunks = new MeshStandardMaterial({ color: '#8d7a6a', roughness: 1 });
  const crowns = new MeshStandardMaterial({ color: '#7fb58a', roughness: 1, flatShading: true });
  const trunkShape = new CylinderGeometry(0.12, 0.17, 1.6, 6);
  const crownShape = new ConeGeometry(1.25, 3.4, 7);
  return TREES.map((point, index) => {
    const tree = new Group();
    const trunk = new Mesh(trunkShape, trunks);
    trunk.position.y = 0.8;
    const crown = new Mesh(crownShape, crowns);
    crown.position.y = 3;
    tree.add(trunk, crown);
    tree.scale.setScalar(0.85 + ((index * 37) % 10) / 28);
    tree.rotation.y = index;
    tree.position.copy(toWorld(point, 0.15));
    tree.traverse((part) => {
      part.castShadow = true;
    });
    return tree;
  });
}
