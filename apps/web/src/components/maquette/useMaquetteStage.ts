import { useCallback, useEffect, useRef, useState } from 'react';
import { CAMPUS_ROOMS, type MaquetteLevel } from './campusPlan';
import { MaquetteStage } from './MaquetteStage';
import { useAmbience } from './useAmbience';

export type StageStatus = 'loading' | 'ready' | 'failed';

export interface DrillProgress {
  outside: number;
  isRunning: boolean;
}

const NEXT_LEVEL: Record<MaquetteLevel, MaquetteLevel> = { roof: 'upper', upper: 'ground', ground: 'roof' };

/** Owns the 3D scene of the model and keeps it in step with the level, the room, the routes and the drill of the page. */
export function useMaquetteStage() {
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const frameRef = useRef<HTMLDivElement>(null);
  const stageRef = useRef<MaquetteStage | null>(null);
  const followsDrillRef = useRef(false);
  const { ambience, setAmbience } = useAmbience();
  const firstAmbienceRef = useRef(ambience);
  const [status, setStatus] = useState<StageStatus>('loading');
  const [level, setLevel] = useState<MaquetteLevel>('roof');
  const [roomId, setRoomId] = useState<string | null>(null);
  const [hasRoutes, setHasRoutes] = useState(false);
  const [drill, setDrill] = useState<DrillProgress | null>(null);

  const showLevel = useCallback((next: MaquetteLevel) => {
    followsDrillRef.current = false;
    setLevel(next);
  }, []);

  const enterRoom = useCallback((id: string) => {
    const room = CAMPUS_ROOMS.find((candidate) => candidate.id === id);
    if (!room || !stageRef.current) return;
    setLevel(room.floor);
    setRoomId(id);
    stageRef.current.enterRoom(id);
  }, []);

  useEffect(() => {
    const canvas = canvasRef.current;
    const frame = frameRef.current;
    if (!canvas || !frame) return;
    let isCurrent = true;
    let stage: MaquetteStage;
    try {
      stage = new MaquetteStage({
        canvas,
        frame,
        reducedMotion: window.matchMedia('(prefers-reduced-motion: reduce)').matches,
        ambience: firstAmbienceRef.current,
        onPress: (pressedRoom) => {
          if (pressedRoom) {
            enterRoom(pressedRoom);
            return;
          }
          followsDrillRef.current = false;
          setLevel((current) => NEXT_LEVEL[current]);
        },
        onStop: (id) => {
          setRoomId(id);
          setLevel(CAMPUS_ROOMS.find((room) => room.id === id)?.floor ?? 'upper');
        },
        onDrill: (outside, isRunning, isUpperBusy) => {
          setDrill((current) => (
            current?.outside === outside && current.isRunning === isRunning ? current : { outside, isRunning }
          ));
          if (isUpperBusy || !followsDrillRef.current) return;
          followsDrillRef.current = false;
          setLevel('ground');
        },
      });
    } catch {
      setStatus('failed');
      return;
    }
    stageRef.current = stage;
    const observer = new ResizeObserver(() => stage.resize());
    observer.observe(canvas);
    observer.observe(frame);
    stage.load().then(
      () => {
        if (!isCurrent) return;
        setStatus('ready');
        stage.loadInteriors().catch((error: unknown) => console.warn('The interiors of the campus model did not load', error));
      },
      () => isCurrent && setStatus('failed'),
    );
    return () => {
      isCurrent = false;
      observer.disconnect();
      stage.dispose();
      stageRef.current = null;
    };
  }, [enterRoom]);

  useEffect(() => stageRef.current?.setLevel(level), [level]);
  useEffect(() => stageRef.current?.setRoutesVisible(hasRoutes), [hasRoutes]);
  useEffect(() => stageRef.current?.setAmbience(ambience), [ambience]);

  const leaveRoom = useCallback(() => {
    stageRef.current?.leaveRooms();
    setRoomId(null);
  }, []);

  const toggleRoutes = () => {
    if (hasRoutes) {
      stageRef.current?.stopDrill();
      followsDrillRef.current = false;
      setDrill(null);
    } else if (level === 'roof') {
      setLevel('upper');
    }
    setHasRoutes(!hasRoutes);
  };

  const startDrill = () => {
    setLevel('upper');
    followsDrillRef.current = true;
    stageRef.current?.startDrill();
  };

  return {
    canvasRef, frameRef, stageRef, status, ambience, setAmbience, level, showLevel, roomId, enterRoom, leaveRoom,
    hasRoutes, toggleRoutes, drill, startDrill,
  };
}
