import { Trash2 } from 'lucide-react';
import type { Formatter } from '../../format';
import { deviceName, type ScreensCopy } from '../../screensCopy';
import type { MediaAsset, MediaFile } from '../../services/displaysApi';
import MediaPreview from './MediaPreview';

/** Describes a file in one line: kind, size in pixels, duration and weight. */
export function mediaFacts(file: MediaFile, text: ScreensCopy, format: Formatter): string {
  return [
    file.type === 'video' ? text.video : text.image,
    `${file.width} × ${file.height}`,
    file.duration_seconds ? format.seconds(file.duration_seconds) : null,
    format.bytes(file.bytes),
  ].filter(Boolean).join(', ');
}

interface MediaLibraryProps {
  media: MediaAsset[];
  text: ScreensCopy;
  format: Formatter;
  onRemove: (asset: MediaAsset) => void;
}

/** Uploaded files with the screens that use them. A file in use cannot be deleted. */
export default function MediaLibrary({ media, text, format, onRemove }: MediaLibraryProps) {
  if (media.length === 0) return <p className="adm-empty">{text.noMedia}</p>;
  return (
    <ul className="adm-media-grid">
      {media.map((asset) => {
        const inUse = asset.screen_ids.length > 0;
        return (
          <li key={asset.id}>
            <div className="adm-thumb"><MediaPreview file={asset} fit="contain" text={text} compact /></div>
            <div className="adm-media-info">
              <h3 title={asset.name}>{asset.name}</h3>
              <p className="adm-hint">{mediaFacts(asset, text, format)}</p>
              <p className="adm-hint">
                {inUse ? text.usedBy(asset.screen_ids.map((id) => deviceName(id, text)).join(', ')) : text.unused}
              </p>
            </div>
            <button
              type="button"
              className="adm-icon-button"
              disabled={inUse}
              aria-label={text.removeOf(asset.name)}
              title={inUse ? text.inUse : text.remove}
              onClick={() => onRemove(asset)}
            >
              <Trash2 aria-hidden="true" />
            </button>
          </li>
        );
      })}
    </ul>
  );
}
