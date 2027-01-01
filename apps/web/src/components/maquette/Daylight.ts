import { Color, DirectionalLight, HemisphereLight, Vector3, type Scene } from 'three';
import { LOOKS, type Ambience } from './ambience';
import { toWorld } from './planSpace';

const CHANGE_SECONDS = 1.6;
const INSIDE_SKY = new Color('#fffaf2');
const INSIDE_GROUND = new Color('#d9d0f5');
const INSIDE_STRENGTH = 1.9;
/** Share of the way into a room from which the cut of the walls is out of sight. */
const OPEN_SHARE = 0.9;
const SHADOW_HALF_SIZE = 48;

interface Mix {
  sky: Color;
  ground: Color;
  sun: Color;
  ink: Color;
  rooms: Color;
  windows: Color;
  sunFrom: Vector3;
  skyStrength: number;
  sunStrength: number;
  lit: number;
}

/** Values that the materials of the model read, shared by all of them. */
export class GlowUniforms {
  readonly cutInk = { value: new Color() };
  /** The cut of the walls is only painted while the model is open. */
  readonly isOpen = { value: true };
  readonly roomGlow = { value: new Color() };
  readonly windowGlow = { value: new Color() };
  readonly litStrength = { value: 0 };
}

/** Sun, sky and lamps of the scene, which change smoothly from one hour of the day to another. */
export class Daylight {
  readonly glow = new GlowUniforms();
  private readonly hemisphere = new HemisphereLight();
  private readonly sun = new DirectionalLight();
  private readonly middle = toWorld({ u: 22, v: 16 }, 0);
  private from = mixOf('day');
  private to = mixOf('day');
  private share = 1;
  private insideShare = 0;

  constructor(scene: Scene) {
    this.sun.target.position.copy(this.middle);
    this.sun.castShadow = true;
    this.sun.shadow.mapSize.set(2048, 2048);
    this.sun.shadow.normalBias = 0.06;
    this.sun.shadow.bias = -0.0006;
    this.sun.shadow.radius = 3;
    Object.assign(this.sun.shadow.camera, {
      left: -SHADOW_HALF_SIZE, right: SHADOW_HALF_SIZE, top: SHADOW_HALF_SIZE, bottom: -SHADOW_HALF_SIZE, near: 1, far: 170,
    });
    scene.add(this.hemisphere, this.sun, this.sun.target);
    this.apply();
  }

  change(ambience: Ambience, isInstant: boolean): void {
    this.from = this.current();
    this.to = mixOf(ambience);
    this.share = isInstant ? 1 : 0;
    this.apply();
  }

  /** Blends in the even light of the rooms while the camera is in one, from 0 to 1. */
  setInside(share: number): void {
    if (share === this.insideShare) return;
    this.insideShare = share;
    this.glow.isOpen.value = share < OPEN_SHARE;
    this.apply();
  }

  /** Advances the change and tells whether the light has moved. */
  step(seconds: number): boolean {
    if (this.share === 1) return false;
    this.share = Math.min(1, this.share + seconds / CHANGE_SECONDS);
    this.apply();
    return true;
  }

  dispose(): void {
    this.sun.shadow.dispose();
  }

  private current(): Mix {
    const share = this.share * this.share * (3 - 2 * this.share);
    const number = (key: 'skyStrength' | 'sunStrength' | 'lit') => this.from[key] + (this.to[key] - this.from[key]) * share;
    const color = (key: 'sky' | 'ground' | 'sun' | 'ink' | 'rooms' | 'windows') => this.from[key].clone().lerp(this.to[key], share);
    return {
      sky: color('sky'), ground: color('ground'), sun: color('sun'), ink: color('ink'), rooms: color('rooms'), windows: color('windows'),
      sunFrom: this.from.sunFrom.clone().lerp(this.to.sunFrom, share),
      skyStrength: number('skyStrength'), sunStrength: number('sunStrength'), lit: number('lit'),
    };
  }

  private apply(): void {
    const mix = this.current();
    this.hemisphere.color.copy(mix.sky).lerp(INSIDE_SKY, this.insideShare * 0.6);
    this.hemisphere.groundColor.copy(mix.ground).lerp(INSIDE_GROUND, this.insideShare * 0.8);
    this.hemisphere.intensity = mix.skyStrength + Math.max(0, INSIDE_STRENGTH - mix.skyStrength) * 0.55 * this.insideShare;
    this.sun.color.copy(mix.sun);
    this.sun.intensity = mix.sunStrength;
    this.sun.position.copy(this.middle).add(mix.sunFrom);
    this.glow.cutInk.value.copy(mix.ink).convertLinearToSRGB();
    this.glow.roomGlow.value.copy(mix.rooms);
    this.glow.windowGlow.value.copy(mix.windows);
    this.glow.litStrength.value = mix.lit;
  }
}

function mixOf(ambience: Ambience): Mix {
  const look = LOOKS[ambience];
  return {
    sky: new Color(look.sky),
    ground: new Color(look.ground),
    sun: new Color(look.sun),
    ink: new Color(look.ink),
    rooms: new Color(look.rooms).multiplyScalar(look.roomsStrength),
    windows: new Color(look.windows).multiplyScalar(look.windowsStrength),
    sunFrom: new Vector3(...look.sunFrom),
    skyStrength: look.skyStrength,
    sunStrength: look.sunStrength,
    lit: look.litStrength,
  };
}
