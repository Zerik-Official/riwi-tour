import type { ScreensCopy } from '../../screensCopy';
import type { MediaFile, Power, ScreenFit } from '../../services/displaysApi';
import MediaPreview from './MediaPreview';

interface ScreenDisplayProps {
  kind: string;
  power: Power;
  content: (MediaFile & { fit: ScreenFit }) | null;
  text: ScreensCopy;
}

/** Draws a screen of the campus: lit with its content when it is effectively on, dark when it is not. */
export default function ScreenDisplay({ kind, power, content, text }: ScreenDisplayProps) {
  return (
    <div className="adm-screen" data-kind={kind} data-power={power}>
      <div>
        {content ? (
          <MediaPreview file={content} fit={content.fit} text={text} />
        ) : (
          <span className="adm-media-fallback">
            <span>{text.defaultContent}</span>
            <small>{text.defaultContentHint}</small>
          </span>
        )}
      </div>
    </div>
  );
}
