import { BackSide, DoubleSide, FrontSide, Mesh, MeshStandardMaterial, type Object3D, type Side } from 'three';
import type { GlowUniforms } from './Daylight';

/** Inside of the rooms of RIWI on each floor in the axes of the model, `x0, z0, x1, z1` for each wing of the building. */
const ROOMS = {
  ground: ['vec4(-16.15, 11.95, -6.45, 40.6)'],
  upper: ['vec4(-16.15, 11.95, -6.45, 40.6)', 'vec4(-46.6, 11.95, -16.15, 21.15)'],
};
const GLASS_OPACITY = 0.45;

type Finish = 'Solid' | 'Glass' | 'Lit';

interface LayerOptions {
  glow: GlowUniforms;
  /** Whether the back of its faces is the solid cut of the walls. */
  isCut: boolean;
  castsShadow: boolean;
  /** Floor whose lamps shine on it. */
  rooms: keyof typeof ROOMS | null;
}

/**
 * A part of the model that shows, hides and fades as one. Its meshes share one material per finish, so the scene changes
 * of material a handful of times per frame instead of once per piece of furniture.
 */
export class ModelLayer {
  private readonly materials = new Map<string, MeshStandardMaterial>();
  private readonly solids: Mesh[] = [];

  constructor(readonly root: Object3D, private readonly options: LayerOptions) {
    const parts: Mesh[] = [];
    root.traverse((part) => {
      if (part instanceof Mesh) parts.push(part);
    });
    parts.forEach((part) => {
      const source = part.material as MeshStandardMaterial;
      const finish: Finish = source.name === 'Glass' || source.name === 'Lit' ? source.name : 'Solid';
      const isShell = /Shell/.test(part.name) || /Shell/.test(part.parent?.name ?? '');
      const isSplit = options.isCut && isShell && finish !== 'Glass';
      part.material = this.materialOf(finish, isSplit ? FrontSide : DoubleSide);
      if (isSplit) part.add(this.backOf(part, finish));
      part.receiveShadow = true;
      if (finish !== 'Glass') this.solids.push(part);
      source.dispose();
    });
    this.setShadow(options.castsShadow);
  }

  /**
   * Back of the faces of `part`, drawn a little further away. Walls that touch share a plane, and without the distance
   * the front of one and the back of the other would flicker as the camera moves.
   */
  private backOf(part: Mesh, finish: Finish): Mesh {
    const back = new Mesh(part.geometry, this.materialOf(finish, BackSide));
    back.receiveShadow = true;
    return back;
  }

  setShadow(isCast: boolean): void {
    this.solids.forEach((mesh) => {
      mesh.castShadow = isCast;
    });
  }

  /** Opacity of the whole layer; at 0 it is not drawn. */
  fade(opacity: number): void {
    this.root.visible = opacity > 0;
    this.materials.forEach((material) => {
      const own = Number(material.userData.opacity) * opacity;
      const isTransparent = own < 1;
      if (material.transparent !== isTransparent) {
        material.transparent = isTransparent;
        material.needsUpdate = true;
      }
      material.opacity = own;
    });
  }

  private materialOf(finish: Finish, side: Side): MeshStandardMaterial {
    const key = `${finish}-${side}`;
    const known = this.materials.get(key);
    if (known) return known;
    const opacity = finish === 'Glass' ? GLASS_OPACITY : 1;
    const material = new MeshStandardMaterial({
      vertexColors: true, flatShading: true, roughness: 0.9, side, shadowSide: DoubleSide, transparent: opacity < 1, opacity,
    });
    if (side === BackSide) Object.assign(material, { polygonOffset: true, polygonOffsetFactor: 1, polygonOffsetUnits: 4 });
    material.userData.opacity = opacity;
    addGlow(material, finish, side === BackSide, this.options);
    this.materials.set(key, material);
    return material;
  }
}

/** Adds to a material the light of the lamps over the rooms, the glow of its finish and the flat colour of the cut walls. */
function addGlow(material: MeshStandardMaterial, finish: Finish, isInked: boolean, { glow, rooms }: LayerOptions): void {
  const emission = { Solid: '', Glass: 'totalEmissiveRadiance += windowGlow;', Lit: 'totalEmissiveRadiance += vColor.rgb * litStrength;' }[finish];
  const inRooms = rooms && ROOMS[rooms].map((wing) => `isInside(${wing})`).join(' || ');
  material.onBeforeCompile = (shader) => {
    Object.assign(shader.uniforms, glow);
    shader.vertexShader = shader.vertexShader
      .replace('void main() {', 'varying vec2 vPlan;\nvoid main() {')
      .replace('#include <project_vertex>', `#include <project_vertex>
        vec4 planPosition = vec4(transformed, 1.0);
        #ifdef USE_INSTANCING
          planPosition = instanceMatrix * planPosition;
        #endif
        vPlan = (modelMatrix * planPosition).xz;`);
    shader.fragmentShader = shader.fragmentShader
      .replace('void main() {', `varying vec2 vPlan;
        uniform vec3 cutInk;
        uniform bool isOpen;
        uniform vec3 roomGlow;
        uniform vec3 windowGlow;
        uniform float litStrength;
        bool isInside(vec4 wing) { return all(greaterThan(vPlan, wing.xy)) && all(lessThan(vPlan, wing.zw)); }
        void main() {`)
      .replace('#include <emissivemap_fragment>', `#include <emissivemap_fragment>
        ${emission}
        ${inRooms ? `if (${inRooms}) totalEmissiveRadiance += diffuseColor.rgb * roomGlow;` : ''}`)
      .replace('#include <dithering_fragment>', `#include <dithering_fragment>
        ${isInked ? 'if (isOpen) gl_FragColor.rgb = cutInk;' : ''}`);
  };
  material.customProgramCacheKey = () => `campus-${finish}-${isInked}-${rooms}`;
}
