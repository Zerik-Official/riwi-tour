import { CapsuleGeometry, Color, InstancedMesh, Matrix4, MeshLambertMaterial, Vector3 } from 'three';
import { DRILL_GROUPS } from './evacuationPlan';
import { FLOOR_HEIGHT } from './campusPlan';
import { toWorld } from './planSpace';

/** Metres per second of the animation, several times faster than a real walk. */
const SPEED = 4.2;
const GAP_SECONDS = 0.34;
const BODY_HEIGHT = 1.55;
const COLORS = ['#6b5cff', '#ff9a83', '#211a61', '#aaa2ff', '#f6c453'];

interface Person {
  points: Vector3[];
  lengths: number[];
  total: number;
  delay: number;
  side: number;
  rest: Vector3;
}

/** People that walk out of the rooms along the routes of the plan. */
export class EvacuationDrill {
  readonly mesh: InstancedMesh;
  private readonly people: Person[] = [];
  private readonly matrix = new Matrix4();
  private readonly position = new Vector3();
  private readonly direction = new Vector3();
  private elapsed = 0;

  constructor() {
    const gathered = new Map<string, number>();
    DRILL_GROUPS.forEach((group, groupIndex) => {
      const points = group.path.map((point) => toWorld(point, FLOOR_HEIGHT.ground));
      const lengths = points.slice(1).map((point, index) => point.distanceTo(points[index]));
      const total = lengths.reduce((sum, length) => sum + length, 0);
      const place = points[points.length - 1].toArray().join();
      for (let index = 0; index < group.people; index += 1) {
        const order = gathered.get(place) ?? 0;
        gathered.set(place, order + 1);
        const ring = 0.9 + 0.62 * Math.sqrt(order);
        const angle = order * 2.4;
        this.people.push({
          points,
          lengths,
          total,
          delay: index * GAP_SECONDS + groupIndex * 0.12,
          side: index % 2 === 0 ? 0.26 : -0.26,
          rest: new Vector3(Math.cos(angle) * ring * 0.45, 0, Math.sin(angle) * ring),
        });
      }
    });
    const geometry = new CapsuleGeometry(0.24, BODY_HEIGHT - 0.48, 3, 8);
    geometry.translate(0, BODY_HEIGHT / 2, 0);
    this.mesh = new InstancedMesh(geometry, new MeshLambertMaterial(), this.people.length);
    this.mesh.frustumCulled = false;
    this.mesh.visible = false;
    this.people.forEach((_, index) => this.mesh.setColorAt(index, new Color(COLORS[index % COLORS.length])));
  }

  get size(): number {
    return this.people.length;
  }

  /** How many people have reached the end of their way. */
  get outside(): number {
    return this.people.filter((person) => this.distanceOf(person) >= person.total).length;
  }

  /** Whether somebody is still on the upper floor or on the stairs. */
  get isUpperBusy(): boolean {
    return this.people.some((person) => this.place(person).y > FLOOR_HEIGHT.ground + 0.1);
  }

  restart(): void {
    this.elapsed = 0;
  }

  /**
   * Moves everybody.
   * @param ceiling People over this height are hidden, for the views that take their floor off.
   * @returns Whether somebody is still walking.
   */
  advance(seconds: number, ceiling: number): boolean {
    this.elapsed += seconds;
    this.people.forEach((person, index) => {
      const position = this.place(person);
      const scale = position.y > ceiling ? 0 : 1;
      this.matrix.makeScale(scale, scale, scale).setPosition(position);
      this.mesh.setMatrixAt(index, this.matrix);
    });
    this.mesh.instanceMatrix.needsUpdate = true;
    return this.outside < this.people.length;
  }

  dispose(): void {
    this.mesh.geometry.dispose();
    (this.mesh.material as MeshLambertMaterial).dispose();
    this.mesh.dispose();
  }

  private distanceOf(person: Person): number {
    return Math.max(0, this.elapsed - person.delay) * SPEED;
  }

  private place(person: Person): Vector3 {
    let left = this.distanceOf(person);
    const spread = Math.min(1, Math.max(0, (left - person.total + 4) / 4));
    let segment = 0;
    while (segment < person.lengths.length - 1 && left > person.lengths[segment]) {
      left -= person.lengths[segment];
      segment += 1;
    }
    const from = person.points[segment];
    const to = person.points[segment + 1];
    const share = Math.min(1, left / person.lengths[segment]);
    this.direction.subVectors(to, from).setY(0).normalize();
    this.position.lerpVectors(from, to, share);
    this.position.x -= this.direction.z * person.side;
    this.position.z += this.direction.x * person.side;
    return this.position.addScaledVector(person.rest, spread);
  }
}
