import { useEffect, useMemo, useRef, useState } from 'react';
import { useAdminPreferences } from '../AdminPreferences';
import ActionNotice from '../components/ActionNotice';
import { ConfirmDialog } from '../components/AdminDialog';
import ContentDialog from '../components/screens/ContentDialog';
import MediaLibrary from '../components/screens/MediaLibrary';
import MediaUpload from '../components/screens/MediaUpload';
import RoomSection, { groupByRoom } from '../components/screens/RoomSection';
import { PageSkeleton } from '../components/PanelSkeleton';
import { MessagePanel } from '../components/StatusPanel';
import { errorText } from '../errorText';
import { createFormatter } from '../format';
import { useAdminAction } from '../hooks/useAdminAction';
import { useAdminResource } from '../hooks/useAdminResource';
import { deviceName, SCREENS_COPY } from '../screensCopy';
import {
  type ContentDraft,
  deleteMedia,
  type DisplayCatalog,
  type MediaAsset,
  type Power,
  type Screen,
  setComputerPower,
  setScreenContent,
  setScreenPower,
} from '../services/displaysApi';

/** Power and content of every screen of the campus, and the files they can show. */
export default function ScreensPage() {
  const { copy, locale } = useAdminPreferences();
  const text = SCREENS_COPY[locale];
  const format = useMemo(() => createFormatter(locale, '–'), [locale]);
  const displays = useAdminResource<DisplayCatalog>('/admin/displays');
  const library = useAdminResource<{ media: MediaAsset[] }>('/admin/media');
  const { busy, result, run, dismiss } = useAdminAction();
  const [editing, setEditing] = useState<Screen | null>(null);
  const [removing, setRemoving] = useState<MediaAsset | null>(null);
  const libraryHeading = useRef<HTMLHeadingElement>(null);
  const [removedCount, setRemovedCount] = useState(0);

  /** The button that opened the confirmation is gone, so the focus goes to the title of the list. */
  useEffect(() => {
    if (removedCount > 0) libraryHeading.current?.focus();
  }, [removedCount]);

  const error = displays.error ?? library.error;
  const ready = displays.data && library.data;
  if (!ready) {
    if (!error) return <PageSkeleton label={copy.loading} shape="screens" />;
    return (
      <MessagePanel title={copy.loadFailed} text={errorText(error, copy)} alert>
        <div className="adm-actions">
          <button
            type="button"
            className="adm-button"
            onClick={() => {
              displays.reload();
              library.reload();
            }}
          >
            {copy.retry}
          </button>
        </div>
      </MessagePanel>
    );
  }

  const { computers, screens } = displays.data!;
  const { media } = library.data!;

  /** Two changes can answer out of order: an older catalog never replaces a newer one. */
  const applyCatalog = (answer: DisplayCatalog) =>
    displays.setData((current) => (current && current.revision > answer.revision ? current : answer));

  const changePower = (id: string, power: Power, send: typeof setScreenPower) => {
    const name = deviceName(id, text);
    const message = power === 'on' ? text.turnedOn(name) : text.turnedOff(name);
    void run(id, () => send(id, power), applyCatalog, {
      done: ({ revision }) => text.savedRevision(message, revision),
      failed: text.notChanged(name),
    });
  };

  const saveContent = async (screen: Screen, draft: ContentDraft) => {
    const name = deviceName(screen.id, text);
    const saved = await run(screen.id, () => setScreenContent(screen.id, draft), applyCatalog, {
      done: ({ revision }) => text.savedRevision(text.contentSaved(name), revision),
      failed: text.notChanged(name),
    });
    if (!saved) return;
    setEditing(null);
    library.reload();
  };

  const addMedia = (asset: MediaAsset) => library.setData({ media: [...media, asset] });

  const removeMedia = async (asset: MediaAsset) => {
    const removed = await run(
      asset.id,
      () => deleteMedia(asset.id),
      () => library.setData({ media: media.filter(({ id }) => id !== asset.id) }),
      { done: () => text.removed(asset.name), failed: text.removeFailed },
    );
    if (!removed) return;
    setRemoving(null);
    setRemovedCount((count) => count + 1);
  };

  const dialogError = result?.tone === 'error' ? result.text : null;
  const dialogOpen = editing !== null || removing !== null;

  return (
    <>
      <header className="adm-page-head">
        <div>
          <h1>{text.title}</h1>
          <p>{text.text}</p>
        </div>
      </header>

      {screens.length + computers.length === 0 && <MessagePanel title={text.emptyTitle} text={text.emptyText} />}
      {groupByRoom(computers, screens).map((room) => (
        <RoomSection
          key={room.id}
          room={room}
          text={text}
          busy={busy}
          onComputerPower={({ id }, power) => changePower(id, power, setComputerPower)}
          onScreenPower={({ id }, power) => changePower(id, power, setScreenPower)}
          onEdit={(screen) => {
            dismiss();
            setEditing(screen);
          }}
        />
      ))}

      <section className="adm-library" aria-labelledby="media-library">
        <div className="adm-page-head">
          <div>
            <h2 id="media-library" ref={libraryHeading} tabIndex={-1}>{text.libraryTitle}</h2>
            <p>{text.libraryText}</p>
          </div>
          <MediaUpload text={text} format={format} onUploaded={addMedia} />
        </div>
        <MediaLibrary
          media={media}
          text={text}
          format={format}
          onRemove={(asset) => {
            dismiss();
            setRemoving(asset);
          }}
        />
      </section>

      {editing && (
        <ContentDialog
          screen={editing}
          media={media}
          text={text}
          format={format}
          saving={busy.has(editing.id)}
          error={dialogError}
          onUploaded={addMedia}
          onSave={(draft) => void saveContent(editing, draft)}
          onClose={() => setEditing(null)}
        />
      )}
      {removing && (
        <ConfirmDialog
          title={text.removeTitle(removing.name)}
          text={text.removeText}
          confirmLabel={text.removeConfirm}
          busy={busy.has(removing.id)}
          error={dialogError}
          onConfirm={() => void removeMedia(removing)}
          onClose={() => setRemoving(null)}
        />
      )}
      <ActionNotice result={dialogOpen ? null : result} onDismiss={dismiss} />
    </>
  );
}
