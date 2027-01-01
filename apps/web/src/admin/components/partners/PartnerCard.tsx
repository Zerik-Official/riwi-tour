import { ArrowLeft, ArrowRight, Pencil, Trash2 } from 'lucide-react';
import type { PartnersCopy } from '../../partnersCopy';
import type { Partner } from '../../services/partnersApi';
import Switch from '../Switch';

/** Direction of a move in the order of the wall. */
export type Step = -1 | 1;

interface PartnerCardProps {
  partner: Partner;
  /** Position on the wall, from 1. */
  position: number;
  total: number;
  text: PartnersCopy;
  busy: boolean;
  dragging: boolean;
  onDragStart: () => void;
  onDragEnd: () => void;
  onDrop: () => void;
  onMove: (step: Step) => void;
  onVisibility: (active: boolean) => void;
  onEdit: () => void;
  onRemove: () => void;
}

/** One partner of the wall. It can be moved by dragging it or with its arrows. */
export default function PartnerCard(props: PartnerCardProps) {
  const { partner, position, total, text, busy, dragging } = props;
  const { name, website_url: website, active, logo } = partner;
  const steps = [
    { step: -1, label: text.moveBefore(name), Icon: ArrowLeft, blocked: position === 1 },
    { step: 1, label: text.moveAfter(name), Icon: ArrowRight, blocked: position === total },
  ] as const;

  return (
    <li
      className="adm-partner"
      data-partner={partner.id}
      data-dragging={dragging}
      data-hidden={!active}
      draggable
      onDragStart={(event) => {
        event.dataTransfer.effectAllowed = 'move';
        event.dataTransfer.setData('text/plain', name);
        props.onDragStart();
      }}
      onDragEnd={props.onDragEnd}
      onDragOver={(event) => event.preventDefault()}
      onDrop={(event) => {
        event.preventDefault();
        props.onDrop();
      }}
    >
      <div className="adm-partner-logo">
        <img src={logo.url} alt={text.logoOf(name)} width={logo.width} height={logo.height} loading="lazy" draggable={false} />
      </div>
      <div className="adm-partner-name">
        <h2 title={name}>{name}</h2>
        {website && (
          <a href={website} target="_blank" rel="noopener noreferrer" draggable={false}>
            {website.replace(/^https?:\/\/(www\.)?/, '').replace(/\/$/, '')}
          </a>
        )}
      </div>
      <div className="adm-device">
        <p className="adm-hint">{active ? text.visible : text.hidden}</p>
        <Switch label={text.visibilityOf(name)} checked={active} disabled={busy} onChange={props.onVisibility} />
      </div>
      <div className="adm-partner-tools">
        {steps.map(({ step, label, Icon, blocked }) => (
          <button
            key={step}
            type="button"
            className="adm-icon-button"
            data-step={step}
            disabled={blocked}
            aria-label={label}
            title={label}
            onClick={() => props.onMove(step)}
          >
            <Icon aria-hidden="true" />
          </button>
        ))}
        <span className="sr-only">{text.position(position, total)}</span>
        <button type="button" className="adm-icon-button" aria-label={text.editOf(name)} title={text.edit} onClick={props.onEdit}>
          <Pencil aria-hidden="true" />
        </button>
        <button type="button" className="adm-icon-button" aria-label={text.removeOf(name)} title={text.remove} onClick={props.onRemove}>
          <Trash2 aria-hidden="true" />
        </button>
      </div>
    </li>
  );
}
