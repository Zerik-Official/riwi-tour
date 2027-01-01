import { MathUtils } from 'three';
import { JOURNEY_LENGTH } from './journeyPath';

/** Pixels of wheel that walk from one room to the next. */
const WHEEL_PER_STOP = 640;
const LONGEST_PUSH = 0.3;
const LINE_HEIGHT = 16;
/** How far ahead of the camera the wheel can pull it, in stops. */
const LEASH = 1;
/** Seconds without input before the camera walks on to a room, and how little has to be walked to go to the next one. */
const SETTLE_SECONDS = 0.22;
const SETTLE_SHARE = 0.1;
const SMOOTH_SECONDS = 0.42;
const STOPS_PER_SECOND = 0.5;
const LONGEST_TRIP_SECONDS = 4.5;
const REST = 0.0004;
const LOOK_PER_PIXEL = 0.0035;
const MAX_LOOK_PITCH = 0.5;

interface JourneyControlsOptions {
  /** Element whose wheel, drags and swipes move the visitor. */
  surface: HTMLElement;
  canvas: HTMLCanvasElement;
  reducedMotion: boolean;
  onChange: () => void;
}

/** Turns the wheel, the finger and the buttons of the page into a smooth walk along the journey, without an end. */
export class JourneyControls {
  progress = 0;
  lookYaw = 0;
  lookPitch = 0;
  private goal = 0;
  private velocity = 0;
  private speedLimit = STOPS_PER_SECOND;
  private idleSeconds = Infinity;
  private direction = 1;
  private isOn = false;
  private pointer: { id: number; x: number; y: number } | null = null;
  private pushed = 0;

  constructor(private readonly options: JourneyControlsOptions) {}

  /** Stop the visitor is at or nearest to. */
  get stop(): number {
    return MathUtils.euclideanModulo(Math.round(this.progress), JOURNEY_LENGTH);
  }

  start(stop: number): void {
    this.progress = stop;
    this.goal = stop;
    this.velocity = 0;
    this.lookYaw = 0;
    this.lookPitch = 0;
    this.idleSeconds = Infinity;
    if (this.isOn) return;
    this.isOn = true;
    const { surface, canvas } = this.options;
    surface.addEventListener('wheel', this.handleWheel, { passive: false });
    canvas.addEventListener('pointerdown', this.handleDown);
    canvas.addEventListener('pointermove', this.handleMove);
    canvas.addEventListener('pointerup', this.handleUp);
    canvas.addEventListener('pointercancel', this.handleUp);
  }

  end(): void {
    if (!this.isOn) return;
    this.isOn = false;
    this.pointer = null;
    const { surface, canvas } = this.options;
    surface.removeEventListener('wheel', this.handleWheel);
    canvas.removeEventListener('pointerdown', this.handleDown);
    canvas.removeEventListener('pointermove', this.handleMove);
    canvas.removeEventListener('pointerup', this.handleUp);
    canvas.removeEventListener('pointercancel', this.handleUp);
  }

  /** Walks to a stop by the shortest side of the loop. */
  goTo(stop: number): void {
    const half = JOURNEY_LENGTH / 2;
    const from = Math.round(this.goal);
    this.walkTo(from + MathUtils.euclideanModulo(stop - from + half, JOURNEY_LENGTH) - half);
  }

  /** Walks some stops forwards or backwards. */
  move(stops: number): void {
    this.walkTo(Math.round(this.goal) + stops);
  }

  /** Advances the walk and tells whether it goes on. */
  step(seconds: number): boolean {
    this.idleSeconds += seconds;
    if (this.idleSeconds !== Infinity && this.idleSeconds > SETTLE_SECONDS && !this.pointer) {
      this.goal = this.direction > 0 ? Math.ceil(this.goal - SETTLE_SHARE) : Math.floor(this.goal + SETTLE_SHARE);
      this.idleSeconds = Infinity;
    }
    const before = this.progress;
    this.approach(seconds);
    const walked = Math.abs(this.progress - before);
    const calm = Math.exp(-walked * 14);
    this.lookYaw *= calm;
    this.lookPitch *= calm;
    return this.progress !== this.goal || this.idleSeconds !== Infinity;
  }

  private walkTo(goal: number): void {
    this.goal = goal;
    this.idleSeconds = Infinity;
    this.speedLimit = Math.max(STOPS_PER_SECOND, Math.abs(goal - this.progress) / LONGEST_TRIP_SECONDS);
    if (this.options.reducedMotion) {
      this.progress = goal;
      this.velocity = 0;
      this.lookYaw = 0;
      this.lookPitch = 0;
    }
    this.options.onChange();
  }

  /** Critically damped spring towards the goal, with a top speed. */
  private approach(seconds: number): void {
    if (!seconds) return;
    const omega = 2 / SMOOTH_SECONDS;
    const x = omega * seconds;
    const decay = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x);
    const reach = this.speedLimit * SMOOTH_SECONDS;
    const change = MathUtils.clamp(this.progress - this.goal, -reach, reach);
    const target = this.progress - change;
    const pull = (this.velocity + omega * change) * seconds;
    this.velocity = (this.velocity - omega * pull) * decay;
    this.progress = target + (change + pull) * decay;
    if (Math.abs(this.goal - this.progress) < REST && Math.abs(this.velocity) < REST * 20) {
      this.progress = this.goal;
      this.velocity = 0;
    }
  }

  private push(stops: number): void {
    if (!stops) return;
    this.direction = Math.sign(stops);
    if (this.options.reducedMotion) {
      this.pushed += stops;
      if (Math.abs(this.pushed) < LONGEST_PUSH) return;
      this.pushed = 0;
      this.move(this.direction);
      return;
    }
    this.speedLimit = STOPS_PER_SECOND;
    this.goal = MathUtils.clamp(this.goal + stops, this.progress - LEASH, this.progress + LEASH);
    this.idleSeconds = 0;
    this.options.onChange();
  }

  private readonly handleWheel = (event: WheelEvent): void => {
    if (event.ctrlKey) return;
    event.preventDefault();
    const unit = event.deltaMode === WheelEvent.DOM_DELTA_LINE ? LINE_HEIGHT : event.deltaMode === WheelEvent.DOM_DELTA_PAGE ? window.innerHeight : 1;
    this.push(MathUtils.clamp((event.deltaY * unit) / WHEEL_PER_STOP, -LONGEST_PUSH, LONGEST_PUSH));
  };

  private readonly handleDown = (event: PointerEvent): void => {
    if (this.pointer) return;
    this.pointer = { id: event.pointerId, x: event.clientX, y: event.clientY };
    this.options.canvas.setPointerCapture(event.pointerId);
  };

  private readonly handleMove = (event: PointerEvent): void => {
    if (this.pointer?.id !== event.pointerId) return;
    const x = event.clientX - this.pointer.x;
    const y = event.clientY - this.pointer.y;
    this.pointer = { id: event.pointerId, x: event.clientX, y: event.clientY };
    this.lookYaw += x * LOOK_PER_PIXEL;
    if (event.pointerType === 'touch') this.push((-y / window.innerHeight) * 1.6);
    else this.lookPitch = MathUtils.clamp(this.lookPitch + y * LOOK_PER_PIXEL, -MAX_LOOK_PITCH, MAX_LOOK_PITCH);
    this.options.onChange();
  };

  private readonly handleUp = (event: PointerEvent): void => {
    if (this.pointer?.id !== event.pointerId) return;
    this.pointer = null;
    this.options.onChange();
  };
}
