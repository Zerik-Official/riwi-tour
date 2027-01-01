import { useEffect, useState } from 'react';
import { ambienceAt, type Ambience } from './ambience';

const CHECK_MILLISECONDS = 60_000;

/** Light of the model: the one there is now in Barranquilla, until the visitor picks another. */
export function useAmbience() {
  const [now, setNow] = useState(() => ambienceAt(new Date()));
  const [picked, setAmbience] = useState<Ambience | null>(null);

  useEffect(() => {
    const timer = window.setInterval(() => setNow(ambienceAt(new Date())), CHECK_MILLISECONDS);
    return () => window.clearInterval(timer);
  }, []);

  return { ambience: picked ?? now, setAmbience };
}
