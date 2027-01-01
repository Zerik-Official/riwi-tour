import { useState } from 'react';
import { useAdminPreferences } from '../../AdminPreferences';
import type { Formatter } from '../../format';
import { deviceName, type ScreensCopy } from '../../screensCopy';
import type { ContentDraft, MediaAsset, Screen, ScreenFit } from '../../services/displaysApi';
import AdminDialog from '../AdminDialog';
import { mediaFacts } from './MediaLibrary';
import MediaPreview from './MediaPreview';
import MediaUpload from './MediaUpload';
import ScreenDisplay from './ScreenDisplay';

const FITS: readonly ScreenFit[] = ['cover', 'contain'];

interface ContentDialogProps {
  screen: Screen;
  media: MediaAsset[];
  text: ScreensCopy;
  format: Formatter;
  saving: boolean;
  /** Failure of the last attempt to save. */
  error: string | null;
  onUploaded: (asset: MediaAsset) => void;
  onSave: (draft: ContentDraft) => void;
  onClose: () => void;
}

/** Chooses what a screen shows, with a preview of the result. Nothing changes until it is saved. */
export default function ContentDialog(props: ContentDialogProps) {
  const { screen, media, text, format, saving, error, onUploaded, onSave, onClose } = props;
  const { copy } = useAdminPreferences();
  const [draft, setDraft] = useState<ContentDraft>({
    media_id: screen.content?.media_id ?? null,
    fit: screen.content?.fit ?? 'cover',
    loop: screen.content?.loop ?? true,
  });
  const chosen = media.find(({ id }) => id === draft.media_id);
  const change = (values: Partial<ContentDraft>) => setDraft((current) => ({ ...current, ...values }));

  return (
    <AdminDialog title={text.contentOf(deviceName(screen.id, text))} wide locked={saving} onClose={onClose}>
      <form
        className="adm-content-form"
        onSubmit={(event) => {
          event.preventDefault();
          if (!saving) onSave(draft);
        }}
      >
        <div className="adm-stack">
          <ScreenDisplay
            kind={screen.kind}
            power="on"
            content={chosen ? { ...chosen, fit: draft.fit } : null}
            text={text}
          />
          <fieldset className="adm-choices" disabled={!chosen}>
            <legend>{text.fit}</legend>
            {FITS.map((fit) => (
              <label key={fit}>
                <input type="radio" name="fit" checked={draft.fit === fit} onChange={() => change({ fit })} />
                {text.fits[fit]}
              </label>
            ))}
          </fieldset>
          {chosen?.type === 'video' && (
            <label className="adm-check">
              <input type="checkbox" checked={draft.loop} onChange={(event) => change({ loop: event.target.checked })} />
              {text.loop}
            </label>
          )}
        </div>
        <div className="adm-stack">
          <fieldset className="adm-picker">
            <legend>{text.chooseContent}</legend>
            <label>
              <input
                type="radio"
                name="media"
                checked={draft.media_id === null}
                onChange={() => change({ media_id: null })}
              />
              <span className="adm-thumb" />
              <span>
                <strong>{text.defaultContent}</strong>
                <small>{text.defaultContentHint}</small>
              </span>
            </label>
            {media.map((asset) => (
              <label key={asset.id}>
                <input
                  type="radio"
                  name="media"
                  checked={draft.media_id === asset.id}
                  onChange={() => change({ media_id: asset.id })}
                />
                <span className="adm-thumb"><MediaPreview file={asset} fit="contain" text={text} compact /></span>
                <span>
                  <strong>{asset.name}</strong>
                  <small>{mediaFacts(asset, text, format)}</small>
                </span>
              </label>
            ))}
          </fieldset>
          <MediaUpload
            quiet
            text={text}
            format={format}
            onUploaded={(asset) => {
              onUploaded(asset);
              change({ media_id: asset.id });
            }}
          />
        </div>
        <footer>
          {error && <p role="alert" className="adm-notice adm-notice-error">{error}</p>}
          <div className="adm-actions adm-dialog-actions">
            <button type="button" className="adm-button adm-button-quiet" disabled={saving} onClick={onClose}>
              {copy.cancel}
            </button>
            <button type="submit" className="adm-button" disabled={saving}>{saving ? copy.saving : text.saveContent}</button>
          </div>
        </footer>
      </form>
    </AdminDialog>
  );
}
