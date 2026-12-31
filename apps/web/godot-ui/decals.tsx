import type { ReactNode } from "react";
import cityHall from "../public/colaboradores/22-Alcaldia-de-barranquilla_Aliados-esrategicos_Riwi-fit.jpg";
import chamber from "../public/colaboradores/26-Camara-de-comercio_Aliados-esrategicos_Riwi-fit.jpg";
import riwi from "../public/assets/riwi-logo.png";

/** One picture printed on a wall of the campus, in the folder of `apps/godot` that uses it. */
export interface Decal {
  name: string;
  folder: string;
  scale: number;
  view: ReactNode;
}

const RECEPTION = "world/exterior/reception";
const UPPER = "world/exterior/upper";
const COLUMNS = 16;
const FACES = 117;

/** Heading over the partners, the logotypes of the city hall and RIWI, and the empty browser window of the partners. */
function ReceptionBoard() {
  return (
    <div className="relative h-[675px] w-[875px] font-sign text-[#2b2c33]">
      <div className="flex flex-col items-center pt-1 leading-none font-bold">
        <p className="flex items-baseline gap-3 text-[56px]">
          <span className="-mr-2 text-[72px] font-black text-riwi-indigo">&lt;/</span>
          Gracias
          <span className="text-[46px] font-medium italic">a ustedes</span>
          <span className="text-[50px]">estamos</span>
        </p>
        <p className="-mt-1 flex items-center gap-3 text-[70px]">
          <span className="bg-riwi-indigo px-4 pt-1 pb-3 font-code text-[52px] font-normal text-white italic">transformando</span>
          vidas<span className="font-black text-riwi-indigo">&gt;</span>
        </p>
      </div>
      <div className="mt-3 flex items-center justify-center gap-10">
        <svg className="absolute size-0">
          <filter id="ink" x="0" y="0" width="1" height="1" colorInterpolationFilters="sRGB">
            <feColorMatrix values="0 0 0 0 0.17  0 0 0 0 0.17  0 0 0 0 0.2  -0.5 -0.6 -0.4 0 1.4" />
          </filter>
        </svg>
        <img src={cityHall} className="h-[62px] filter-[url(#ink)]" />
        <img src={riwi} className="h-[66px] brightness-0 opacity-80" />
      </div>
      <div className="absolute inset-x-0 bottom-0 h-[435px] overflow-hidden rounded-[16px] border-[4px] border-[#22232b]">
        <div className="flex h-[48px] items-center justify-end gap-2.5 bg-riwi-indigo pr-5">
          <i className="size-2.5 rounded-full bg-[#57b26a]" />
          <i className="size-2.5 rounded-full bg-[#e5533d]" />
          <i className="size-2.5 rounded-full bg-[#e08a3c]" />
        </div>
      </div>
    </div>
  );
}

/** Board of the graduates of the year. The faces are generic silhouettes, nobody is portrayed. */
function Yearbook() {
  const shirts = ["#30364f", "#6b2f3a", "#e8e8ee", "#2f5d50", "#1d1f2b"];
  const skins = ["#c98d63", "#8d5a3b", "#e0ac84", "#6f4630"];
  return (
    <div className="flex h-[360px] w-[500px] flex-col bg-[#1b2370] px-4 pt-3 font-sign text-white">
      <div className="flex items-center gap-4 font-bold">
        <span className="border-b-4 border-[#57b28a] text-[20px] leading-tight">ANUARIO</span>
        <span className="text-[24px]">&lt;2026&gt;</span>
        <span className="ml-auto w-36 text-right text-[8px] leading-tight font-normal italic">Reconociendo el talento de los coders que transforman el futuro</span>
      </div>
      <div className="mt-2 flex flex-wrap justify-center gap-x-[7px] gap-y-[9px]">
        {Array.from({ length: FACES }, (_, k) => (
          <span key={k} style={{ width: `calc(${100 / COLUMNS}% - 7px)` }}>
            <svg viewBox="0 0 20 20" className="rounded-full bg-[#e9ebf5]">
              <circle cx="10" cy="8" r="3.6" fill={skins[(k * 7) % 4]} />
              <path d="M6.2 7.4a3.8 3.8 0 0 1 7.6 0c-2 0-5-1.6-7.6 0" fill="#1c1613" />
              <path d="M3 20c0-5 3-7.4 7-7.4s7 2.4 7 7.4" fill={shirts[(k * 11) % 5]} />
            </svg>
          </span>
        ))}
      </div>
    </div>
  );
}

function ExitSign() {
  return (
    <div className="flex h-[90px] w-[180px] items-center justify-center rounded-full bg-[#12804a]">
      <svg viewBox="0 0 48 32" className="h-16 fill-none stroke-white stroke-[4] [stroke-linecap:round] [stroke-linejoin:round]">
        <circle cx="22" cy="5" r="2" className="fill-white stroke-2" />
        <path d="m20 12-5 5m5-5 7 1 4 4m-11-5 1 8 6 3 1 6M21 20l-4 5-6 1" />
        <path d="M37 10h7m-3-3 3 3-3 3" className="stroke-2" />
      </svg>
    </div>
  );
}

/** Evacuation plan of the floor in its white frame, as a drawing too small to be read. */
function PlanSign() {
  return (
    <div className="h-[130px] w-[180px] border-[5px] border-[#c9ccd2] bg-white p-2">
      <div className="h-2 w-24 bg-riwi-indigo" />
      <svg viewBox="0 0 80 46" className="mt-1 fill-none stroke-[#5d6270] stroke-[1.4]">
        <path d="M2 2h50v18h26v24H2zM2 20h50M26 2v18M26 28v16M52 20v24" />
        <path d="M8 24h38" className="stroke-[#12804a]" />
      </svg>
    </div>
  );
}

/** Phrase printed on the panel of the hall stair. */
function StairPhrase() {
  return (
    <div className="flex h-[200px] w-[800px] items-center justify-center font-sign text-[46px] leading-none text-[#23243a]">
      <div className="relative">
        <p className="flex items-end">
          <span className="mr-3 text-[92px] leading-[0.8] font-bold text-[#474ba6]">&lt;/</span>
          <span>Escoge bien tus <b className="text-[50px] italic">batallas,</b></span>
        </p>
        <p className="mt-2 ml-8 flex items-center">
          ellas definen el
          <b className="ml-3 rounded-[18px] bg-[#474ba6] px-4 pt-1 pb-3 text-[48px] text-white italic">éxito de tu vida</b>
          <span className="ml-4 text-[72px] leading-[0.6] font-bold text-[#474ba6]">&gt;</span>
        </p>
      </div>
    </div>
  );
}

/** Green pill that leads down the stair to the way out. */
function StairsSign() {
  return (
    <div className="flex h-[90px] w-[180px] items-center justify-center rounded-full bg-[#12804a]">
      <svg viewBox="0 0 56 32" className="h-16 fill-none stroke-white stroke-[4] [stroke-linecap:round] [stroke-linejoin:round]">
        <circle cx="38" cy="4" r="2" className="fill-white stroke-2" />
        <path d="m37 10-3 8m3-8 6 4 3-2m-9-2-6 3-1 4m4 1 5 3 1 6m-6-9-3 5-5 2" className="stroke-[3]" />
        <path d="M4 12h7v5h7v5h7v5h9" className="stroke-[3]" />
      </svg>
    </div>
  );
}

/** Green board over the emergency equipment of the hall. */
function EquipmentSign({ label }: { label: string }) {
  return (
    <div className="flex h-[70px] w-[180px] items-center gap-3 rounded-[6px] bg-[#12804a] px-3 font-sign text-[19px] leading-tight font-bold text-white">
      <svg viewBox="0 0 20 20" className="h-10 shrink-0 rounded-[3px] bg-white fill-[#12804a]">
        <path d="M8 3h4v5h5v4h-5v5H8v-5H3V8h5z" />
      </svg>
      {label}
    </div>
  );
}

/** Name of a room on an indigo pill, over a green one that shows behind its end, with the Spanish name below when it differs. */
function RoomSign({ name, detail }: { name: string; detail?: string }) {
  return (
    <div className="relative h-[60px] w-[180px] font-sign text-white">
      <i className="absolute inset-y-0 right-0 w-[80px] rounded-full bg-[#1f9d63]" />
      <div className="absolute inset-y-0 left-0 flex w-[166px] flex-col items-center justify-center rounded-full bg-[#383c94] leading-none">
        <span className="text-[17px] font-bold">{name}</span>
        {detail && <span className="mt-1 text-[11px] italic">{detail}</span>}
      </div>
    </div>
  );
}

/** Lilac stripe with the name of RIWI along the walls of the observation room of Be-Labs. */
function LabsStripe() {
  return (
    <div className="flex h-[40px] w-[400px] items-center justify-around bg-[#c9c5ee] font-code text-[22px] text-riwi-indigo italic">
      <span>&lt;/Riwi&gt;</span>
      <span>&lt;/Riwi&gt;</span>
      <span>&lt;/Riwi&gt;</span>
    </div>
  );
}

const WORDMARK = "flex h-[80px] w-fit items-center px-1 font-sign leading-none text-[#2b2c33]";

export const DECALS: Decal[] = [
  { name: "reception_board", folder: RECEPTION, scale: 2, view: <ReceptionBoard /> },
  { name: "yearbook", folder: RECEPTION, scale: 2, view: <Yearbook /> },
  { name: "exit_sign", folder: RECEPTION, scale: 1, view: <ExitSign /> },
  { name: "plan_sign", folder: RECEPTION, scale: 1, view: <PlanSign /> },
  { name: "factory_sign", folder: RECEPTION, scale: 2, view: <RoomSign name="Software Factory" /> },
  { name: "office_sign", folder: RECEPTION, scale: 2, view: <RoomSign name="Administración" /> },
  { name: "partner_chamber", folder: RECEPTION, scale: 1, view: <img src={chamber} className="h-[166px]" /> },
  { name: "partner_foundever", folder: RECEPTION, scale: 2, view: <div className={`${WORDMARK} text-[56px]`}>foundever</div> },
  { name: "partner_jamar", folder: RECEPTION, scale: 2, view: <div className={`${WORDMARK} pb-3 text-[60px] font-bold`}>jamar</div> },
  {
    name: "partner_blackbird", folder: RECEPTION, scale: 2,
    view: <div className={`${WORDMARK} text-[34px] tracking-[0.12em]`}>BLACKBIRD LABS</div>,
  },
  { name: "room_1_sign", folder: UPPER, scale: 2, view: <RoomSign name="Meeting Room 1" detail="Sala 1" /> },
  { name: "room_2_sign", folder: UPPER, scale: 2, view: <RoomSign name="Meeting Room 2" detail="Sala 2" /> },
  { name: "room_3_sign", folder: UPPER, scale: 2, view: <RoomSign name="Meeting Room 3" detail="Sala 3" /> },
  { name: "labs_sign", folder: UPPER, scale: 2, view: <RoomSign name="Be-Labs" /> },
  { name: "women_sign", folder: UPPER, scale: 2, view: <RoomSign name="Baño de mujeres" /> },
  { name: "men_sign", folder: UPPER, scale: 2, view: <RoomSign name="Baño de hombres" /> },
  { name: "stair_phrase", folder: UPPER, scale: 1, view: <StairPhrase /> },
  { name: "stairs_sign", folder: UPPER, scale: 1, view: <StairsSign /> },
  { name: "stretcher_sign", folder: RECEPTION, scale: 1, view: <EquipmentSign label="Camilla de emergencia" /> },
  { name: "first_aid_sign", folder: RECEPTION, scale: 1, view: <EquipmentSign label="Botiquín" /> },
  { name: "labs_stripe", folder: UPPER, scale: 1, view: <LabsStripe /> },
];
