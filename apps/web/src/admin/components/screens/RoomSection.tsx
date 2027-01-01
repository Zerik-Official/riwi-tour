import { Monitor } from 'lucide-react';
import { deviceName, type ScreensCopy } from '../../screensCopy';
import type { Computer, Power, Screen } from '../../services/displaysApi';
import Switch from '../Switch';
import ScreenDisplay from './ScreenDisplay';

/** A computer with the screens it drives, or one screen that works on its own. */
interface Station {
  id: string;
  computer: Computer | null;
  screens: Screen[];
}

export interface Room {
  id: string;
  stations: Station[];
}

/** Groups the catalog by room, in the order of the catalog. */
export function groupByRoom(computers: Computer[], screens: Screen[]): Room[] {
  const known = new Set(computers.map(({ id }) => id));
  const stations: (Station & { room: string })[] = [
    ...computers.map((computer) => ({
      id: computer.id,
      room: computer.room,
      computer,
      screens: screens.filter(({ computer_id }) => computer_id === computer.id),
    })),
    ...screens
      .filter(({ computer_id }) => computer_id === null || !known.has(computer_id))
      .map((screen) => ({ id: screen.id, room: screen.room, computer: null, screens: [screen] })),
  ];
  return [...new Set(stations.map(({ room }) => room))].map((id) => ({
    id,
    stations: stations.filter(({ room }) => room === id),
  }));
}

function screenState({ power, effective_power }: Screen, text: ScreensCopy): string {
  if (effective_power === 'on') return text.on;
  return power === 'on' ? text.offByComputer : text.off;
}

interface RoomSectionProps {
  room: Room;
  text: ScreensCopy;
  /** Ids of the devices with a change in progress. */
  busy: ReadonlySet<string>;
  onComputerPower: (computer: Computer, power: Power) => void;
  onScreenPower: (screen: Screen, power: Power) => void;
  onEdit: (screen: Screen) => void;
}

/** Devices of one room, drawn as they are in the experience. */
export default function RoomSection({ room, text, busy, onComputerPower, onScreenPower, onEdit }: RoomSectionProps) {
  const toPower = (on: boolean): Power => (on ? 'on' : 'off');
  return (
    <section className="adm-room" aria-label={deviceName(room.id, text)}>
      <h2>{deviceName(room.id, text)}</h2>
      <ul className="adm-stations">
        {room.stations.map(({ id, computer, screens }) => (
          <li key={id} className="adm-station">
            {screens.map((screen) => {
              const name = deviceName(screen.id, text);
              return (
                <div key={screen.id} className="adm-station-screen">
                  <ScreenDisplay kind={screen.kind} power={screen.effective_power} content={screen.content} text={text} />
                  <div className="adm-device">
                    <div>
                      <h3>{name}</h3>
                      <p className="adm-hint">{screenState(screen, text)}</p>
                    </div>
                    <Switch
                      label={name}
                      checked={screen.power === 'on'}
                      disabled={busy.has(screen.id)}
                      onChange={(on) => onScreenPower(screen, toPower(on))}
                    />
                  </div>
                  <button
                    type="button"
                    className="adm-button adm-button-quiet"
                    aria-label={text.changeOf(name)}
                    onClick={() => onEdit(screen)}
                  >
                    {text.change}
                  </button>
                  <code title={screen.id}>{screen.id}</code>
                </div>
              );
            })}
            {computer && (
              <div className="adm-device adm-computer">
                <Monitor aria-hidden="true" />
                <div>
                  <h3>{deviceName(computer.id, text)}</h3>
                  <p className="adm-hint">{computer.power === 'on' ? text.computerOn : text.computerOff}</p>
                </div>
                <Switch
                  label={deviceName(computer.id, text)}
                  checked={computer.power === 'on'}
                  disabled={busy.has(computer.id)}
                  onChange={(on) => onComputerPower(computer, toPower(on))}
                />
              </div>
            )}
          </li>
        ))}
      </ul>
    </section>
  );
}
