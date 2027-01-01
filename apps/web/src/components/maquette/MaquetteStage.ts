import {
  ACESFilmicToneMapping,
  Euler,
  Group,
  MathUtils,
  Mesh,
  type Object3D,
  PCFShadowMap,
  PerspectiveCamera,
  Plane,
  Quaternion,
  Raycaster,
  Scene,
  Vector2,
  Vector3,
  WebGLRenderer,
} from 'three';
import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js';
import { MeshoptDecoder } from 'three/examples/jsm/libs/meshopt_decoder.module.js';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import type { Ambience } from './ambience';
import { buildClosedAreas, buildFabricaGround, buildGround } from './campusGround';
import { CAMPUS_ROOMS, FLOOR_HEIGHT, type CampusFloor, type MaquetteLevel, type PlanPoint } from './campusPlan';
import { Daylight } from './Daylight';
import { EvacuationDrill } from './EvacuationDrill';
import { JourneyControls } from './JourneyControls';
import { journeyPose } from './journeyPath';
import { JOURNEY } from './journeyPlan';
import { ModelLayer } from './ModelLayer';
import { fitView, OVERHEAD_FIELD_OF_VIEW, VIEW_DIRECTION, type OverheadView } from './overheadView';
import { toPlan, toWorld } from './planSpace';
import { buildRouteArrows } from './routeArrows';

const MODEL_URL = `${import.meta.env.BASE_URL}assets/campus/campus-maquette.glb`;
const INTERIORS_URL = `${import.meta.env.BASE_URL}assets/campus/campus-interiors.glb`;
const LIFT_SECONDS = 0.9;
const LIFT_HEIGHT = 16;
const CLICK_TOLERANCE = 6;
const ENTER_SECONDS = 2.6;
const LEAVE_SECONDS = 2;
/** Height over a room from which the camera comes down into it. */
const DIVE_HEIGHT = 15;
/** Share of the way in from which the ceilings close over the camera. */
const CEILING_SHARE = 0.86;
const INSIDE_FIELD_OF_VIEW = 62;
/** Narrowest horizontal field of view inside the rooms, for the tall screens of phones. */
const INSIDE_MIN_ACROSS = 52;
const OVERHEAD_RANGE = { near: 1, far: 600 };
const INSIDE_RANGE = { near: 0.07, far: 140 };
/** The sign over the door of Calle 40 is drawn larger from above, where its real size could not be read. */
const SIGN_CENTER = new Vector3(-6, 5.26, 26.1);
const SIGN_SCALE = 1.7;
/** How far the sign comes down to rest on the cut walls of the ground floor. */
const SIGN_DROP = 1.55;
/** Average seconds per frame over which the scene is drawn with fewer pixels. */
const SLOW_FRAME = 1 / 38;
const MAX_PIXEL_RATIO = 2;

type Mode = 'above' | 'entering' | 'inside' | 'leaving';

/** A point drawn by the page over the canvas. */
export interface StageAnchor {
  id: string;
  element: HTMLElement;
  at: PlanPoint;
  floor: CampusFloor;
}

interface StageOptions {
  canvas: HTMLCanvasElement;
  /** Box of the page that the model has to fit in while it is seen from above. */
  frame: HTMLElement;
  reducedMotion: boolean;
  ambience: Ambience;
  /** A click on the model, with the room under the pointer. */
  onPress: (roomId: string | null) => void;
  onDrill: (outside: number, isRunning: boolean, isUpperBusy: boolean) => void;
  /** The visitor has come near another room of the walk. */
  onStop: (roomId: string) => void;
}

interface Shot {
  position: Vector3;
  rotation: Quaternion;
}

/**
 * Scene of the model of the campus, seen from above or from inside its rooms. It only draws when something changes, so a
 * still model costs nothing, and it knows nothing about React: the page tells it what to show.
 */
export class MaquetteStage {
  private readonly renderer: WebGLRenderer;
  private readonly scene = new Scene();
  private readonly camera = new PerspectiveCamera(OVERHEAD_FIELD_OF_VIEW, 1, OVERHEAD_RANGE.near, OVERHEAD_RANGE.far);
  private readonly controls: OrbitControls;
  private readonly journey: JourneyControls;
  private readonly daylight: Daylight;
  private readonly drill = new EvacuationDrill();
  private readonly arrows = { upper: buildRouteArrows('upper'), ground: buildRouteArrows('ground') };
  private readonly layers = new Map<string, ModelLayer>();
  private readonly lifts = new Map<string, number>([['Lid', 0], ['Upper', 0]]);
  private readonly sign = new Group();
  private readonly fabricaGround = buildFabricaGround();
  private readonly closedAreas = buildClosedAreas();
  private anchors: StageAnchor[] = [];
  private level: MaquetteLevel = 'roof';
  private hasRoutes = false;
  private isDrilling = false;
  private mode: Mode = 'above';
  /** How far the camera is into the rooms, from 0 over the building to 1 inside. */
  private insideShare = 0;
  private stop = 0;
  private readonly above: Shot = { position: new Vector3(), rotation: new Quaternion() };
  /** Only used to find out how to look at a point. */
  private readonly eye = new PerspectiveCamera();
  private viewShare = 1;
  private readonly viewFrom = { target: new Vector3(), position: new Vector3() };
  private readonly viewTo = { target: new Vector3(), position: new Vector3() };
  private readonly free = { width: 1, height: 1, offsetX: 0, offsetY: 0 };
  private readonly size = { width: 1, height: 1 };
  private pixelRatio = Math.min(window.devicePixelRatio, MAX_PIXEL_RATIO);
  private frameSeconds = 1 / 60;
  private frame = 0;
  private lastTime = 0;
  private isDisposed = false;
  private pressedAt: { x: number; y: number } | null = null;
  private readonly raycaster = new Raycaster();
  private readonly projected = new Vector3();

  constructor(private readonly options: StageOptions) {
    const { canvas, reducedMotion } = options;
    this.renderer = new WebGLRenderer({ canvas, antialias: true, alpha: true, powerPreference: 'high-performance' });
    this.renderer.toneMapping = ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.05;
    this.renderer.shadowMap.enabled = true;
    this.renderer.shadowMap.type = PCFShadowMap;
    this.renderer.shadowMap.autoUpdate = false;
    this.camera.rotation.order = 'YXZ';

    this.controls = new OrbitControls(this.camera, canvas);
    this.controls.enableZoom = false;
    this.controls.enablePan = false;
    this.controls.minPolarAngle = 0.12;
    this.controls.maxPolarAngle = 1.25;
    this.controls.addEventListener('change', this.requestFrame);
    this.controls.addEventListener('start', this.stopViewChange);
    this.journey = new JourneyControls({
      surface: canvas.parentElement?.parentElement ?? canvas, canvas, reducedMotion, onChange: this.requestFrame,
    });
    canvas.style.touchAction = 'pan-y';
    canvas.addEventListener('pointerdown', this.handlePointerDown);
    canvas.addEventListener('pointerup', this.handlePointerUp);
    canvas.addEventListener('pointermove', this.handlePointerMove);

    this.daylight = new Daylight(this.scene);
    this.daylight.change(options.ambience, true);
    this.sign.position.copy(SIGN_CENTER);
    this.fabricaGround.visible = false;
    this.scene.add(buildGround(), this.fabricaGround, this.closedAreas, this.sign, this.drill.mesh, this.arrows.upper, this.arrows.ground);
    this.refreshShadows();
  }

  /** Downloads the model. Rejects when it cannot be read. */
  async load(): Promise<void> {
    await this.addModel(MODEL_URL, ['Ground', 'Upper', 'Lid', 'Sign'], true);
    if (this.isDisposed) return;
    const sign = this.layers.get('Sign')?.root;
    if (sign) {
      this.sign.add(sign);
      sign.position.copy(SIGN_CENTER).negate();
    }
    this.setLevel(this.level, true);
  }

  /** Downloads the ceilings of the rooms and the Fábrica, which are not in sight at first. */
  async loadInteriors(): Promise<void> {
    await this.addModel(INTERIORS_URL, ['GroundCrown', 'UpperCrown', 'Fabrica'], false);
    if (this.isDisposed) return;
    this.updateLayers();
    await this.renderer.compileAsync(this.scene, this.camera);
    this.requestFrame();
  }

  /** Keeps every element over its point of the model. */
  setAnchors(anchors: StageAnchor[]): void {
    this.anchors = anchors;
    this.requestFrame();
  }

  setLevel(level: MaquetteLevel, isInstant = false): void {
    this.level = level;
    if (this.mode === 'above') this.moveView(isInstant);
    if (isInstant || this.options.reducedMotion) this.finishLifts();
    this.updateLayers();
    this.requestFrame();
  }

  setAmbience(ambience: Ambience): void {
    this.daylight.change(ambience, this.options.reducedMotion);
    this.refreshShadows();
    this.requestFrame();
  }

  /** Shows or hides the arrows of the plan and the place they lead to. */
  setRoutesVisible(isVisible: boolean): void {
    if (this.hasRoutes === isVisible) return;
    this.hasRoutes = isVisible;
    if (this.mode === 'above' && this.level === 'ground') this.moveView(false);
    this.updateLayers();
    this.refreshShadows();
    this.requestFrame();
  }

  startDrill(): void {
    this.drill.restart();
    this.drill.mesh.visible = true;
    this.isDrilling = true;
    this.requestFrame();
  }

  stopDrill(): void {
    this.isDrilling = false;
    this.drill.mesh.visible = false;
    this.requestFrame();
  }

  /** Flies into a room, or walks to it when the camera is already inside. */
  enterRoom(roomId: string): void {
    const stop = JOURNEY.findIndex((candidate) => candidate.roomId === roomId);
    if (stop < 0) return;
    if (this.mode === 'inside') {
      this.journey.goTo(stop);
      return;
    }
    if (this.mode === 'above') {
      this.above.position.copy(this.camera.position);
      this.above.rotation.copy(this.camera.quaternion);
    }
    this.stopViewChange();
    this.controls.enabled = false;
    this.options.canvas.style.touchAction = 'none';
    this.options.canvas.style.cursor = '';
    this.stop = stop;
    this.journey.start(stop);
    this.mode = 'entering';
    if (this.options.reducedMotion) this.insideShare = 1;
    this.updateLayers();
    this.requestFrame();
  }

  /** Walks to the next room, or to the previous one with -1. */
  walk(stops: number): void {
    if (this.mode === 'inside') this.journey.move(stops);
  }

  /** Flies back over the building, to the floor of the room the camera is in. */
  leaveRooms(): void {
    if (this.mode !== 'inside' && this.mode !== 'entering') return;
    this.journey.end();
    const direction = VIEW_DIRECTION;
    const { target, distance } = this.fit(direction);
    this.controls.target.copy(target);
    this.above.position.copy(target).addScaledVector(direction, distance);
    this.eye.position.copy(this.above.position);
    this.eye.lookAt(target);
    this.above.rotation.copy(this.eye.quaternion);
    this.mode = 'leaving';
    this.finishLifts();
    if (this.options.reducedMotion) this.insideShare = 0;
    this.updateLayers();
    this.requestFrame();
  }

  /** Moves the camera closer with a factor under 1 and away with one over 1. */
  zoom(factor: number): void {
    if (this.mode !== 'above') return;
    this.stopViewChange();
    const offset = this.camera.position.clone().sub(this.controls.target);
    const length = Math.min(320, Math.max(32, offset.length() * factor));
    this.camera.position.copy(this.controls.target).add(offset.setLength(length));
    this.controls.update();
    this.requestFrame();
  }

  /** Turns the model around its vertical axis, in radians. */
  turn(angle: number): void {
    if (this.mode !== 'above') return;
    this.stopViewChange();
    this.camera.position.sub(this.controls.target).applyAxisAngle(this.camera.up, angle).add(this.controls.target);
    this.controls.update();
    this.requestFrame();
  }

  /** Reads the size of the canvas and where the page leaves room for the model. */
  resize(): void {
    const canvas = this.options.canvas.getBoundingClientRect();
    const frame = this.options.frame.getBoundingClientRect();
    if (!canvas.width || !canvas.height || !frame.width || !frame.height) return;
    Object.assign(this.size, { width: canvas.width, height: canvas.height });
    Object.assign(this.free, {
      width: frame.width / canvas.width,
      height: frame.height / canvas.height,
      offsetX: frame.left + frame.width / 2 - canvas.left - canvas.width / 2,
      offsetY: frame.top + frame.height / 2 - canvas.top - canvas.height / 2,
    });
    this.renderer.setPixelRatio(this.pixelRatio);
    this.renderer.setSize(canvas.width, canvas.height, false);
    this.updateLens();
    if (this.mode === 'above') this.moveView(true);
    this.requestFrame();
  }

  dispose(): void {
    this.isDisposed = true;
    cancelAnimationFrame(this.frame);
    const { canvas } = this.options;
    canvas.removeEventListener('pointerdown', this.handlePointerDown);
    canvas.removeEventListener('pointerup', this.handlePointerUp);
    canvas.removeEventListener('pointermove', this.handlePointerMove);
    this.journey.end();
    this.controls.dispose();
    this.drill.dispose();
    this.daylight.dispose();
    disposeTree(this.scene);
    this.renderer.dispose();
  }

  private async addModel(url: string, names: readonly string[], castsShadow: boolean): Promise<void> {
    const loader = new GLTFLoader().setMeshoptDecoder(MeshoptDecoder);
    const { scene } = await loader.loadAsync(url);
    if (this.isDisposed) {
      disposeTree(scene);
      return;
    }
    names.forEach((name) => {
      const root = scene.getObjectByName(name);
      if (!root) throw new Error(`The campus model has no part ${name}`);
      const layer = new ModelLayer(root, {
        glow: this.daylight.glow,
        isCut: castsShadow || name === 'Fabrica',
        castsShadow: castsShadow || name === 'Fabrica',
        rooms: name.startsWith('Ground') ? 'ground' : name.startsWith('Upper') ? 'upper' : null,
      });
      this.layers.set(name, layer);
    });
    this.scene.add(scene);
    this.refreshShadows();
  }

  private liftGoal(name: string): number {
    if (name === 'Lid') return this.level === 'roof' ? 0 : 1;
    return this.level === 'ground' && this.mode !== 'inside' ? 1 : 0;
  }

  private finishLifts(): void {
    this.lifts.forEach((_, name) => this.lifts.set(name, this.liftGoal(name)));
    this.refreshShadows();
  }

  /** Puts every part of the model where the level and the camera need it. */
  private updateLayers(): void {
    this.lifts.forEach((share, name) => {
      const layer = this.layers.get(name);
      if (!layer) return;
      const eased = MathUtils.smoothstep(share, 0, 1);
      layer.root.position.y = eased * LIFT_HEIGHT;
      layer.fade(share < 1 ? 1 - Math.max(0, eased - 0.35) / 0.65 : 0);
    });
    const isInside = this.mode === 'inside';
    const ceiling = this.mode === 'leaving' ? 0 : MathUtils.smoothstep(this.insideShare, CEILING_SHARE, 1);
    this.closedAreas.visible = !isInside && ceiling === 0;
    const isUpper = JOURNEY[this.stop].at.height! > FLOOR_HEIGHT.upper;
    this.layers.get('GroundCrown')?.fade(isInside ? 1 : isUpper ? 0 : ceiling);
    this.layers.get('UpperCrown')?.fade(isInside ? 1 : isUpper ? ceiling : 0);
    const hasFabrica = this.hasRoutes && this.level === 'ground' && this.mode === 'above';
    this.layers.get('Fabrica')?.fade(hasFabrica ? 1 : 0);
    this.fabricaGround.visible = hasFabrica && this.layers.has('Fabrica');
    this.arrows.upper.visible = this.hasRoutes && this.level === 'upper' && this.mode === 'above';
    this.arrows.ground.visible = this.hasRoutes && this.level === 'ground' && this.mode === 'above';
    const drop = this.mode === 'inside' ? 0 : MathUtils.smoothstep(this.lifts.get('Upper') ?? 0, 0, 1);
    this.sign.position.y = SIGN_CENTER.y - drop * SIGN_DROP;
    this.sign.scale.setScalar(MathUtils.lerp(SIGN_SCALE, 1, this.insideShare));
  }

  /** Field of view, depth range and place of the model in the canvas for the current share of the way in. */
  private updateLens(): void {
    const { width, height } = this.size;
    const share = MathUtils.smoothstep(this.insideShare, 0, 1);
    this.camera.aspect = width / height;
    const across = MathUtils.degToRad(INSIDE_MIN_ACROSS) / 2;
    const tallest = MathUtils.radToDeg(Math.atan(Math.tan(across) / this.camera.aspect)) * 2;
    this.camera.fov = MathUtils.lerp(OVERHEAD_FIELD_OF_VIEW, Math.max(INSIDE_FIELD_OF_VIEW, tallest), share);
    this.camera.near = share > 0.5 ? INSIDE_RANGE.near : OVERHEAD_RANGE.near;
    this.camera.far = share === 1 ? INSIDE_RANGE.far : OVERHEAD_RANGE.far;
    this.camera.setViewOffset(width, height, -this.free.offsetX * (1 - share), -this.free.offsetY * (1 - share), width, height);
  }

  private fit(direction: Vector3): { target: Vector3; distance: number } {
    const view: OverheadView = this.hasRoutes && this.level === 'ground' ? 'evacuation' : this.level;
    return fitView(view, direction, this.size.width / this.size.height, this.free);
  }

  private moveView(isInstant: boolean): void {
    const direction = this.viewShare < 1 || !this.layers.size
      ? VIEW_DIRECTION
      : this.camera.position.clone().sub(this.controls.target).normalize();
    const { target, distance } = this.fit(direction);
    this.viewFrom.target.copy(this.controls.target);
    this.viewFrom.position.copy(this.camera.position);
    this.viewTo.target.copy(target);
    this.viewTo.position.copy(target).addScaledVector(direction, distance);
    this.viewShare = isInstant || this.options.reducedMotion ? 1 : 0;
    if (this.viewShare === 1) this.applyView();
  }

  private applyView(): void {
    const eased = MathUtils.smoothstep(this.viewShare, 0, 1);
    this.controls.target.lerpVectors(this.viewFrom.target, this.viewTo.target, eased);
    this.camera.position.lerpVectors(this.viewFrom.position, this.viewTo.position, eased);
    this.controls.update();
  }

  /** Puts the camera on the way between its place over the building and the room. */
  private applyInside(): void {
    const pose = journeyPose(this.journey.progress);
    const rotation = new Quaternion().setFromEuler(
      new Euler(pose.pitch + this.journey.lookPitch, pose.yaw + this.journey.lookYaw, 0, 'YXZ'),
    );
    if (this.mode === 'inside') {
      this.camera.position.copy(pose.position);
      this.camera.quaternion.copy(rotation);
      return;
    }
    const share = MathUtils.smootherstep(this.insideShare, 0, 1);
    const over = pose.position.clone().setY(pose.position.y + DIVE_HEIGHT);
    const first = this.above.position.clone().lerp(over, share);
    const second = over.lerp(pose.position, share);
    this.camera.position.lerpVectors(first, second, share);
    this.eye.position.copy(this.camera.position);
    this.eye.lookAt(toWorld(JOURNEY[this.stop].look, 0));
    this.camera.quaternion
      .slerpQuaternions(this.above.rotation, this.eye.quaternion, MathUtils.smoothstep(this.insideShare, 0, 0.45))
      .slerp(rotation, MathUtils.smoothstep(this.insideShare, 0.6, 1));
  }

  /** The sun only reaches the floor the camera is in, as if the one above were not there. */
  private updateInsideShadows(): void {
    const isUpper = this.camera.position.y > FLOOR_HEIGHT.upper;
    this.layers.get('Upper')?.setShadow(isUpper || this.mode !== 'inside');
    this.refreshShadows();
  }

  private refreshShadows(): void {
    this.renderer.shadowMap.needsUpdate = true;
  }

  private readonly stopViewChange = (): void => {
    this.viewShare = 1;
  };

  /** Room of the level on show under a point of the page. */
  private roomAt(clientX: number, clientY: number): string | null {
    if (this.level === 'roof' || this.hasRoutes) return null;
    const { level } = this;
    const bounds = this.options.canvas.getBoundingClientRect();
    const pointer = new Vector2(((clientX - bounds.left) / bounds.width) * 2 - 1, 1 - ((clientY - bounds.top) / bounds.height) * 2);
    this.raycaster.setFromCamera(pointer, this.camera);
    const floor = new Plane(new Vector3(0, 1, 0), -FLOOR_HEIGHT[level] - 0.7);
    const hit = this.raycaster.ray.intersectPlane(floor, this.projected);
    if (!hit) return null;
    const { u, v } = toPlan(hit);
    return CAMPUS_ROOMS.find(({ floor: own, area: [u0, u1, v0, v1] }) => own === level && u > u0 && u < u1 && v > v0 && v < v1)?.id ?? null;
  }

  private readonly handlePointerDown = (event: PointerEvent): void => {
    this.pressedAt = this.mode === 'above' ? { x: event.clientX, y: event.clientY } : null;
  };

  private readonly handlePointerUp = (event: PointerEvent): void => {
    const start = this.pressedAt;
    this.pressedAt = null;
    if (!start || Math.hypot(event.clientX - start.x, event.clientY - start.y) > CLICK_TOLERANCE) return;
    this.options.onPress(this.roomAt(event.clientX, event.clientY));
  };

  private readonly handlePointerMove = (event: PointerEvent): void => {
    if (this.mode !== 'above' || event.buttons || event.pointerType === 'touch') return;
    const room = this.roomAt(event.clientX, event.clientY);
    this.options.canvas.style.cursor = room ? 'pointer' : '';
    this.anchors.forEach(({ id, element }) => element.toggleAttribute('data-hover', id === room));
  };

  private readonly requestFrame = (): void => {
    if (this.frame || this.isDisposed) return;
    this.frame = requestAnimationFrame(this.draw);
  };

  private readonly draw = (time: number): void => {
    this.frame = 0;
    const elapsed = this.lastTime ? (time - this.lastTime) / 1000 : 0;
    const isMoving = this.step(Math.min(0.1, elapsed));
    this.renderer.render(this.scene, this.camera);
    this.placeAnchors();
    if (elapsed) this.watchSpeed(elapsed);
    this.lastTime = isMoving ? time : 0;
    if (isMoving) this.requestFrame();
  };

  /** Draws fewer pixels on the devices that cannot keep the animation smooth. */
  private watchSpeed(seconds: number): void {
    if (seconds > 0.25) return;
    this.frameSeconds += (seconds - this.frameSeconds) * 0.06;
    if (this.frameSeconds < SLOW_FRAME || this.pixelRatio <= 1) return;
    this.pixelRatio = Math.max(1, this.pixelRatio - 0.25);
    this.frameSeconds = 1 / 60;
    this.renderer.setPixelRatio(this.pixelRatio);
  }

  /** Advances every animation and tells whether one is still running. */
  private step(seconds: number): boolean {
    const moves = [this.stepView(seconds), this.stepLifts(seconds), this.stepInside(seconds), this.stepDrill(seconds)];
    if (this.daylight.step(seconds)) {
      this.refreshShadows();
      moves.push(true);
    }
    return moves.includes(true);
  }

  private stepView(seconds: number): boolean {
    if (this.viewShare === 1) return false;
    this.viewShare = Math.min(1, this.viewShare + seconds / LIFT_SECONDS);
    this.applyView();
    return true;
  }

  private stepLifts(seconds: number): boolean {
    const pending = [...this.lifts].filter(([name, share]) => share !== this.liftGoal(name));
    if (!pending.length) return false;
    const change = seconds / LIFT_SECONDS;
    pending.forEach(([name, share]) => {
      const goal = this.liftGoal(name);
      this.lifts.set(name, goal > share ? Math.min(goal, share + change) : Math.max(goal, share - change));
    });
    this.updateLayers();
    if (pending.every(([name]) => this.lifts.get(name) === this.liftGoal(name))) this.refreshShadows();
    return true;
  }

  private stepInside(seconds: number): boolean {
    if (this.mode === 'above') return false;
    if (this.mode === 'inside') {
      const wasUpper = this.camera.position.y > FLOOR_HEIGHT.upper;
      const isWalking = this.journey.step(seconds);
      this.applyInside();
      if (this.camera.position.y > FLOOR_HEIGHT.upper !== wasUpper) this.updateInsideShadows();
      if (this.journey.stop !== this.stop) {
        this.stop = this.journey.stop;
        this.options.onStop(JOURNEY[this.stop].roomId);
      }
      return isWalking;
    }
    const isEntering = this.mode === 'entering';
    this.insideShare = MathUtils.clamp(this.insideShare + seconds / (isEntering ? ENTER_SECONDS : -LEAVE_SECONDS), 0, 1);
    this.applyInside();
    if (this.insideShare === (isEntering ? 1 : 0)) this.arrive(isEntering);
    this.daylight.setInside(this.insideShare);
    this.updateLens();
    this.updateLayers();
    return true;
  }

  private arrive(isInside: boolean): void {
    this.mode = isInside ? 'inside' : 'above';
    if (isInside) this.finishLifts();
    else {
      this.controls.enabled = true;
      this.options.canvas.style.touchAction = 'pan-y';
      this.controls.update();
      this.moveView(false);
    }
    this.updateInsideShadows();
  }

  private stepDrill(seconds: number): boolean {
    if (!this.isDrilling) {
      if (this.drill.mesh.visible) this.drill.advance(0, Infinity);
      return false;
    }
    const ceiling = this.level === 'ground' ? FLOOR_HEIGHT.ground + 2.6 : Infinity;
    this.isDrilling = this.drill.advance(seconds, ceiling);
    this.options.onDrill(this.drill.outside, this.isDrilling, this.drill.isUpperBusy);
    return this.isDrilling;
  }

  private placeAnchors(): void {
    this.anchors.forEach(({ element, at, floor }) => {
      this.projected.copy(toWorld(at, FLOOR_HEIGHT[floor]));
      this.projected.y += 0.9;
      this.projected.project(this.camera);
      const x = ((this.projected.x + 1) / 2) * this.size.width;
      const y = ((1 - this.projected.y) / 2) * this.size.height;
      element.style.transform = `translate(${x.toFixed(1)}px, ${y.toFixed(1)}px) translate(-50%, -50%)`;
    });
  }
}

function disposeTree(root: Object3D): void {
  root.traverse((part) => {
    if (!(part instanceof Mesh)) return;
    part.geometry.dispose();
    [part.material].flat().forEach((material) => {
      material.map?.dispose();
      material.dispose();
    });
  });
}
