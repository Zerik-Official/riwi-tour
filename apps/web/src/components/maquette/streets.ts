import {
  BufferGeometry, CanvasTexture, Color, Float32BufferAttribute, Matrix4, Mesh, MeshBasicMaterial, MeshStandardMaterial,
  PlaneGeometry, SRGBColorSpace, Vector3,
} from 'three';
import type { PlanPoint } from './campusPlan';
import { toWorld } from './planSpace';

/** Edges of both roadways in the axes of the floor plan, measured for the 3D experience. */
export const CALLE_40 = { near: -2.2, far: -9.8, axis: -6 };
export const CARRERA_50 = { near: -3.9, far: -19.1, axis: -11.5 };

const PAINT_HEIGHT = 0.02;
const WHITE = '#ffffff';
const YELLOW = '#ffc861';
const LINE = 0.14;
const DASH = { length: 3, step: 8 };
const ZEBRA = { bar: 0.5, step: 1.08, length: 3.6, gap: 0.7 };
const STOP_LINE = 0.45;
/** Where vehicles stop: after the zebra and a metre more. */
const STOP_GAP = ZEBRA.gap + ZEBRA.length + 1;
/** Outline of a straight arrow as `across, ahead`, with its tip at the origin. */
const ARROW = [[[-0.1, -3.1], [0.1, -3.1], [0.1, -1.1], [-0.1, -1.1]], [[-0.42, -1.2], [0.42, -1.2], [0, 0]]] as const;

/** Paint of the two streets in front of the facades: zebras, stop lines, lanes, bicycle lanes and arrows. */
export function buildStreetPaint(vEnd: number, uEnd: number): Mesh {
  const paint = new PaintSheet();
  paintCrossing(paint);
  paintCalle40(paint, CARRERA_50.near + STOP_GAP, vEnd);
  paintCarrera50(paint, CALLE_40.near + STOP_GAP, uEnd);
  return paint.build();
}

/** Lane line of the stretch of Calle 40 that goes on beside the Fábrica de Cultura. */
export function buildCalle40Extension(vStart: number, vEnd: number): Mesh {
  const paint = new PaintSheet();
  paintDashes(vStart, vEnd, (from, to) => paint.rect(CALLE_40.axis - LINE / 2, CALLE_40.axis + LINE / 2, from, to, WHITE));
  return paint.build();
}

/** Plate with the name of a street lying on the sidewalk, centred on `at` and read towards `ahead`. */
export function buildStreetName(name: string, at: PlanPoint, ahead: Vector3, height: number): Mesh {
  const canvas = document.createElement('canvas');
  canvas.width = 1024;
  canvas.height = 224;
  const texture = new CanvasTexture(canvas);
  texture.colorSpace = SRGBColorSpace;
  texture.anisotropy = 8;
  const font = '800 150px "Plus Jakarta Sans", sans-serif';
  const write = () => {
    const context = canvas.getContext('2d');
    if (!context) return;
    context.clearRect(0, 0, canvas.width, canvas.height);
    context.font = font;
    context.textAlign = 'center';
    context.textBaseline = 'middle';
    context.fillStyle = '#5b4cd6';
    context.beginPath();
    context.roundRect(0, 0, canvas.width, canvas.height, 44);
    context.fill();
    context.fillStyle = '#ffffff';
    context.fillText(name, canvas.width / 2, canvas.height / 2);
    texture.needsUpdate = true;
  };
  write();
  document.fonts.load(font, name).then(write, () => undefined);

  const label = new Mesh(
    new PlaneGeometry((height * canvas.width) / canvas.height, height),
    new MeshBasicMaterial({ map: texture, transparent: true, depthWrite: false }),
  );
  const normal = new Vector3(0, 1, 0);
  label.applyMatrix4(new Matrix4().makeBasis(ahead, new Vector3().crossVectors(normal, ahead), normal));
  label.position.copy(toWorld(at, 0.14));
  return label;
}

function paintCrossing(paint: PaintSheet): void {
  const { near: u1, far: u0 } = CALLE_40;
  const { near: v1, far: v0 } = CARRERA_50;
  const inset = 0.1;
  paint.rect(u0, u1, v0 + inset, v0 + inset + LINE, YELLOW);
  paint.rect(u0, u1, v1 - inset - LINE, v1 - inset, YELLOW);
  paint.rect(u0 + inset, u0 + inset + LINE, v0, v1, YELLOW);
  paint.rect(u1 - inset - LINE, u1 - inset, v0, v1, YELLOW);
  paint.line([u0, v0], [u1, v1], YELLOW);
  paint.line([u0, v1], [u1, v0], YELLOW);
}

function paintCalle40(paint: PaintSheet, stop: number, end: number): void {
  const { near, far, axis } = CALLE_40;
  const zebra = CARRERA_50.near + ZEBRA.gap;
  paintBars(far, near, (from, to) => paint.rect(from, to, zebra, zebra + ZEBRA.length, WHITE));
  paint.rect(far + 0.25, near - 0.25, stop, stop + STOP_LINE, WHITE);
  paintDashes(stop + 2, end, (from, to) => paint.rect(axis - LINE / 2, axis + LINE / 2, from, to, WHITE));
  for (const lane of [-1.85, 1.85]) paint.arrow([axis + lane, stop + 12], [0, 1], WHITE);
}

function paintCarrera50(paint: PaintSheet, stop: number, end: number): void {
  const { near, far, axis } = CARRERA_50;
  const zebra = CALLE_40.near + ZEBRA.gap;
  paintBars(far, near, (from, to) => paint.rect(zebra, zebra + ZEBRA.length, from, to, WHITE));
  paint.rect(stop, stop + STOP_LINE, axis + 0.42, axis + 5.75, WHITE);
  for (const side of [-1, 1]) {
    const across = (offset: number, draw: (from: number, to: number) => void) =>
      draw(axis + side * offset - LINE / 2, axis + side * offset + LINE / 2);
    across(0.2, (from, to) => paint.rect(stop, end, from, to, YELLOW));
    for (const offset of [5.75, 6.2]) across(offset, (from, to) => paint.rect(stop, end, from, to, WHITE));
    across(3, (from, to) => paintDashes(stop + 2, end, (start, finish) => paint.rect(start, finish, from, to, WHITE)));
    for (const lane of [1.6, 4.4]) {
      for (const distance of [12, 40]) paint.arrow([stop + distance, axis + side * lane], [-side, 0], WHITE);
    }
  }
}

function paintBars(start: number, end: number, draw: (from: number, to: number) => void): void {
  const count = Math.floor((end - start - 0.4) / ZEBRA.step);
  const first = (start + end) / 2 - ((count - 1) * ZEBRA.step) / 2;
  for (let index = 0; index < count; index += 1) {
    const middle = first + index * ZEBRA.step;
    draw(middle - ZEBRA.bar / 2, middle + ZEBRA.bar / 2);
  }
}

function paintDashes(start: number, end: number, draw: (from: number, to: number) => void): void {
  for (let from = start; from + DASH.length < end; from += DASH.step) draw(from, from + DASH.length);
}

type Spot = readonly [u: number, v: number];

/** Collects flat shapes lying on the roadway and turns them into a single mesh, drawn in one call. */
class PaintSheet {
  private readonly positions: number[] = [];
  private readonly colors: number[] = [];

  rect(u0: number, u1: number, v0: number, v1: number, color: string): void {
    this.polygon([[u0, v0], [u1, v0], [u1, v1], [u0, v1]], color);
  }

  line([u0, v0]: Spot, [u1, v1]: Spot, color: string): void {
    const length = Math.hypot(u1 - u0, v1 - v0);
    const across = [((v1 - v0) / length) * (LINE / 2), (-(u1 - u0) / length) * (LINE / 2)];
    this.polygon([
      [u0 + across[0], v0 + across[1]], [u1 + across[0], v1 + across[1]],
      [u1 - across[0], v1 - across[1]], [u0 - across[0], v0 - across[1]],
    ], color);
  }

  /** Arrow with its tip at `tip`, pointing along the unit vector `ahead`. */
  arrow(tip: Spot, ahead: Spot, color: string): void {
    for (const part of ARROW) {
      this.polygon(part.map(([side, along]) => [
        tip[0] + ahead[0] * along - ahead[1] * side,
        tip[1] + ahead[1] * along + ahead[0] * side,
      ]), color);
    }
  }

  build(): Mesh {
    const geometry = new BufferGeometry();
    geometry.setAttribute('position', new Float32BufferAttribute(this.positions, 3));
    geometry.setAttribute('normal', new Float32BufferAttribute(this.positions.map((_, index) => (index % 3 === 1 ? 1 : 0)), 3));
    geometry.setAttribute('color', new Float32BufferAttribute(this.colors, 3));
    const mesh = new Mesh(geometry, new MeshStandardMaterial({ vertexColors: true, roughness: 1, polygonOffset: true, polygonOffsetFactor: -1 }));
    mesh.receiveShadow = true;
    return mesh;
  }

  private polygon(spots: readonly Spot[], name: string): void {
    const turn = spots.reduce((area, [u, v], index) => {
      const [nextU, nextV] = spots[(index + 1) % spots.length];
      return area + u * nextV - nextU * v;
    }, 0);
    const upwards = turn > 0 ? spots : [...spots].reverse();
    const color = new Color(name);
    for (let index = 1; index < upwards.length - 1; index += 1) {
      for (const [u, v] of [upwards[0], upwards[index], upwards[index + 1]]) {
        this.positions.push(...toWorld({ u, v }, PAINT_HEIGHT).toArray());
        this.colors.push(color.r, color.g, color.b);
      }
    }
  }
}
