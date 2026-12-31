import {
  AppWindow, ArrowUpDown, Blinds, Building2, Cloud, CloudDrizzle, CloudFog, CloudLightning, CloudRain,
  CloudRainWind, CloudSun, DoorOpen, Eye, Grid2x2, Monitor, Moon, Plane, Radio, Sun, Sunrise, Sunset, X,
} from "lucide-react";
import type { LucideIcon } from "lucide-react";
import type { ReactNode } from "react";
import { createRoot } from "react-dom/client";
import { DECALS } from "./decals";

/** One texture of the game. `scale` is how many pixels of the file go in one pixel of the page. */
interface Sprite {
  name: string;
  scale: number;
  view: ReactNode;
}

const ICONS: Record<string, LucideIcon> = {
  clear: Sun, partly_cloudy: CloudSun, cloudy: Cloud, fog: CloudFog, drizzle: CloudDrizzle, rain: CloudRain,
  heavy_rain: CloudRainWind, thunderstorm: CloudLightning, dawn: Sunrise, day: Sun, dusk: Sunset, night: Moon,
  live: Radio, fly: Plane, street: AppWindow, sede: Building2, aerial: Eye, close: X, door: DoorOpen,
  blind: Blinds, computer: Monitor, elevator: ArrowUpDown, window: Grid2x2,
};

/** Buttons are stretched from their middle, so only the corners and the edges carry detail. */
const BUTTONS: Record<string, string> = {
  button: "border-lavender/15 bg-lavender/8",
  button_hover: "border-lavender-mid/60 bg-lavender/16",
  button_pressed: "border-lavender-mid/40 bg-riwi-ink/70",
  button_on: "border-lavender/70 bg-riwi shadow-[inset_0_1px_0_#ffffff55]",
  button_disabled: "border-lavender/8 bg-lavender/4",
  primary: "border-lavender/40 bg-linear-to-b from-[#7d70ff] to-riwi shadow-[inset_0_1px_0_#ffffff66]",
  primary_hover: "border-lavender/80 bg-linear-to-b from-[#9186ff] to-[#7768ff] shadow-[inset_0_1px_0_#ffffff88]",
  primary_pressed: "border-lavender/30 bg-riwi-hover",
};

const PILLS: Record<string, string> = {
  prompt: "border-lavender/30 bg-riwi-ink/90",
  prompt_hover: "border-lavender-mid bg-riwi-night/95",
  prompt_pressed: "border-lavender-mid bg-riwi-indigo/95",
};

/** Panel with the angle brackets of the RIWI logotype on two of its corners. */
function Panel() {
  return (
    <div className="p-3">
      <div className="relative size-32 rounded-[18px] border border-lavender/20 bg-riwi-ink/92 shadow-[0_4px_10px_#0a0e2280,inset_0_1px_0_#e1deff26]">
        <svg viewBox="0 0 24 24" className="absolute top-2 left-2 size-4 fill-none stroke-riwi stroke-[4]">
          <path d="M15 4 6 12l9 8" />
        </svg>
        <svg viewBox="0 0 24 24" className="absolute right-2 bottom-2 size-4 fill-none stroke-riwi-coral stroke-[4]">
          <path d="m9 4 9 8-9 8" />
        </svg>
      </div>
    </div>
  );
}

const SPRITES: Sprite[] = [
  { name: "panel", scale: 1, view: <Panel /> },
  { name: "card", scale: 1, view: <div className="size-12 rounded-xl border border-lavender/10 bg-black/22" /> },
  ...Object.entries(BUTTONS).map(([name, look]) => ({
    name, scale: 1, view: <div className={`size-12 rounded-[10px] border ${look}`} />,
  })),
  ...Object.entries(PILLS).map(([name, look]) => ({
    name, scale: 1,
    view: (
      <div className="p-2">
        <div className={`h-14 w-20 rounded-full border shadow-[0_3px_7px_#0a0e2288] ${look}`} />
      </div>
    ),
  })),
  {
    name: "key", scale: 1,
    view: <div className="size-8 rounded-lg border border-white border-b-[3px] border-b-lavender-mid bg-lavender" />,
  },
  { name: "track", scale: 1, view: <div className="h-2 w-6 rounded-full bg-lavender/18" /> },
  { name: "track_fill", scale: 1, view: <div className="h-2 w-6 rounded-full bg-riwi" /> },
  {
    name: "knob", scale: 1,
    view: <div className="size-5 rounded-full border-[5px] border-white bg-riwi shadow-[0_0_0_1px_#131a3866]" />,
  },
  ...Object.entries(ICONS).map(([name, Icon]) => ({
    name: `icon_${name}`, scale: 2, view: <Icon className="size-6 stroke-white stroke-2" />,
  })),
];

createRoot(document.getElementById("sheet")!).render(
  <div className="flex w-[900px] flex-wrap gap-6 p-6">
    {SPRITES.map(({ name, scale, view }) => (
      <div key={name} data-sprite={name} data-scale={scale} className="w-fit self-start">{view}</div>
    ))}
    {DECALS.map(({ name, folder, scale, view }) => (
      <div key={name} data-sprite={name} data-folder={folder} data-scale={scale} className="w-fit self-start">{view}</div>
    ))}
  </div>,
);
