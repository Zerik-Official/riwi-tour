import { BufferGeometry, Float32BufferAttribute, Mesh, MeshBasicMaterial, Vector3 } from 'three';
import { FLOOR_HEIGHT, type CampusFloor } from './campusPlan';
import { ROUTES } from './evacuationPlan';
import { toWorld } from './planSpace';

const HALF_WIDTH = 0.13;
const HEAD_HALF_WIDTH = 0.38;
const HEAD_LENGTH = 0.75;
const HEAD_SPACING = 3.4;
const LIFT = 0.12;

/** Builds the green arrows of a floor as one flat mesh. */
export function buildRouteArrows(floor: CampusFloor): Mesh<BufferGeometry, MeshBasicMaterial> {
  const vertices: number[] = [];
  const triangle = (...corners: Vector3[]) => corners.forEach((corner) => vertices.push(corner.x, corner.y, corner.z));

  ROUTES[floor].forEach((route) => {
    const points = route.map((point) => toWorld(point, FLOOR_HEIGHT[floor]).add(new Vector3(0, LIFT, 0)));
    points.slice(1).forEach((to, index) => {
      const from = points[index];
      const along = to.clone().sub(from);
      const length = along.length();
      along.normalize();
      const across = new Vector3(-along.z, 0, along.x).normalize();
      const at = (distance: number, side: number) => from.clone().addScaledVector(along, distance).addScaledVector(across, side);
      const start = -HALF_WIDTH;
      const end = length + HALF_WIDTH;
      triangle(at(start, -HALF_WIDTH), at(end, -HALF_WIDTH), at(end, HALF_WIDTH));
      triangle(at(start, -HALF_WIDTH), at(end, HALF_WIDTH), at(start, HALF_WIDTH));
      const heads = Math.max(1, Math.round(length / HEAD_SPACING));
      for (let head = 0; head < heads; head += 1) {
        const tip = (length * (head + 0.5)) / heads + HEAD_LENGTH / 2;
        triangle(at(tip - HEAD_LENGTH, -HEAD_HALF_WIDTH), at(tip, 0), at(tip - HEAD_LENGTH, HEAD_HALF_WIDTH));
      }
    });
  });

  const geometry = new BufferGeometry();
  geometry.setAttribute('position', new Float32BufferAttribute(vertices, 3));
  const mesh = new Mesh(geometry, new MeshBasicMaterial({ color: '#12a150', side: 2, transparent: true, depthTest: false }));
  mesh.renderOrder = 2;
  mesh.visible = false;
  return mesh;
}
