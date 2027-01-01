import { useEffect, useMemo, useRef, useState } from 'react';
import { Plus } from 'lucide-react';
import { useAdminPreferences } from '../AdminPreferences';
import ActionNotice from '../components/ActionNotice';
import { ConfirmDialog } from '../components/AdminDialog';
import PartnerCard, { type Step } from '../components/partners/PartnerCard';
import PartnerDialog from '../components/partners/PartnerDialog';
import { PageSkeleton } from '../components/PanelSkeleton';
import { MessagePanel } from '../components/StatusPanel';
import { errorText } from '../errorText';
import { createFormatter } from '../format';
import { useAdminAction } from '../hooks/useAdminAction';
import { useAdminResource } from '../hooks/useAdminResource';
import { PARTNERS_COPY } from '../partnersCopy';
import {
  deletePartner,
  type Partner,
  type PartnerList,
  reorderPartners,
  toFileLimits,
  updatePartner,
} from '../services/partnersApi';

const ORDER_CHANGE = 'order';

/** Returns the list with one item in another position. */
function moveItem<T>(items: readonly T[], from: number, to: number): T[] {
  const rest = items.filter((_, index) => index !== from);
  return [...rest.slice(0, to), items[from], ...rest.slice(to)];
}

/** Partner companies of the wall: their logo, their order and whether the experience shows them. */
export default function PartnersPage() {
  const { copy, locale } = useAdminPreferences();
  const text = PARTNERS_COPY[locale];
  const format = useMemo(() => createFormatter(locale, '–'), [locale]);
  const { data, error, reload, setData } = useAdminResource<PartnerList>('/admin/partners');
  const { busy, result, run, announce, dismiss } = useAdminAction();
  const [editing, setEditing] = useState<Partner | 'new' | null>(null);
  const [removing, setRemoving] = useState<Partner | null>(null);
  const [dragged, setDragged] = useState<string | null>(null);
  const [focusTarget, setFocusTarget] = useState<{ selector: string } | null>(null);
  const grid = useRef<HTMLUListElement>(null);
  const title = useRef<HTMLHeadingElement>(null);

  /** Moving or removing a card takes the focus away from it. This gives it back, or takes it to the title. */
  useEffect(() => {
    if (!focusTarget) return;
    const target = grid.current?.querySelector<HTMLElement>(focusTarget.selector) ?? title.current;
    target?.focus();
  }, [focusTarget]);

  if (!data) {
    if (!error) return <PageSkeleton label={copy.loading} shape="partners" />;
    return (
      <MessagePanel title={copy.loadFailed} text={errorText(error, copy)} alert>
        <div className="adm-actions">
          <button type="button" className="adm-button" onClick={reload}>{copy.retry}</button>
        </div>
      </MessagePanel>
    );
  }

  const { partners, limits } = data;

  /** Two changes can answer out of order: an older list never replaces a newer one. */
  const apply = (answer: PartnerList) =>
    setData((current) => (current && current.revision > answer.revision ? current : answer));

  const setVisibility = ({ id, name }: Partner, active: boolean) =>
    run(id, () => updatePartner(id, { active }), apply, {
      done: ({ revision }) => text.revision(active ? text.shown(name) : text.hid(name), revision),
      failed: text.notChanged(name),
    });

  const move = async (from: number, to: number, step?: Step) => {
    if (from === to || from < 0 || to < 0 || to >= partners.length || busy.has(ORDER_CHANGE)) return;
    const { id, name } = partners[from];
    const ids = moveItem(partners, from, to).map((partner) => partner.id);
    const moved = await run(ORDER_CHANGE, () => reorderPartners(ids), apply, {
      done: ({ revision }) => text.revision(text.moved(name, to + 1), revision),
      failed: text.notMoved,
    });
    if (!moved || !step) return;
    const atEdge = to === 0 || to === partners.length - 1;
    setFocusTarget({ selector: `[data-partner="${CSS.escape(id)}"] [data-step="${atEdge ? -step : step}"]` });
  };

  const remove = async ({ id, name }: Partner) => {
    const removed = await run(id, () => deletePartner(id), apply, {
      done: ({ revision }) => text.revision(text.removed(name), revision),
      failed: text.notRemoved(name),
    });
    if (!removed) return;
    setRemoving(null);
    setFocusTarget({ selector: `[data-partner="${CSS.escape(id)}"]` });
  };

  const open = (target: Partner | 'new') => {
    dismiss();
    setEditing(target);
  };

  return (
    <>
      <header className="adm-page-head">
        <div>
          <h1 ref={title} tabIndex={-1}>{text.title}</h1>
          <p>{text.text}</p>
        </div>
        <button type="button" className="adm-button" onClick={() => open('new')}>
          <Plus aria-hidden="true" />
          {text.add}
        </button>
      </header>

      {partners.length === 0 && <MessagePanel title={text.emptyTitle} text={text.emptyText} />}
      {partners.length > 1 && <p className="adm-hint adm-partner-hint">{text.orderHint}</p>}
      <ul ref={grid} className="adm-partners">
        {partners.map((partner, index) => (
          <PartnerCard
            key={partner.id}
            partner={partner}
            position={index + 1}
            total={partners.length}
            text={text}
            busy={busy.has(partner.id)}
            dragging={dragged === partner.id}
            onDragStart={() => setDragged(partner.id)}
            onDragEnd={() => setDragged(null)}
            onDrop={() => void move(partners.findIndex(({ id }) => id === dragged), index)}
            onMove={(step) => void move(index, index + step, step)}
            onVisibility={(active) => void setVisibility(partner, active)}
            onEdit={() => open(partner)}
            onRemove={() => {
              dismiss();
              setRemoving(partner);
            }}
          />
        ))}
      </ul>

      {editing && (
        <PartnerDialog
          partner={editing === 'new' ? null : editing}
          limits={toFileLimits(limits)}
          text={text}
          format={format}
          onChange={apply}
          onSaved={(name, list) => {
            if (list) {
              apply(list);
              const message = editing === 'new' ? text.added(name) : text.updated(name);
              announce({ tone: 'success', text: text.revision(message, list.revision) });
            }
            setEditing(null);
          }}
          onClose={() => setEditing(null)}
        />
      )}
      {removing && (
        <ConfirmDialog
          title={text.removeTitle(removing.name)}
          text={text.removeText}
          confirmLabel={text.removeConfirm}
          busy={busy.has(removing.id)}
          error={result?.tone === 'error' ? result.text : null}
          onConfirm={() => void remove(removing)}
          onClose={() => setRemoving(null)}
        />
      )}
      <ActionNotice result={editing || removing ? null : result} onDismiss={dismiss} />
    </>
  );
}
