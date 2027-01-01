import { useState } from 'react';
import { Film } from 'lucide-react';
import type { ScreensCopy } from '../../screensCopy';
import type { MediaFile, ScreenFit } from '../../services/displaysApi';

interface MediaPreviewProps {
  file: MediaFile;
  fit: ScreenFit;
  text: ScreensCopy;
  /** Leaves out the explanation where there is no room for it. */
  compact?: boolean;
}

/** Shows an image, or the first frame of a video. Most browsers cannot play the format of the videos. */
export default function MediaPreview({ file, fit, text, compact = false }: MediaPreviewProps) {
  const [failedUrl, setFailedUrl] = useState<string | null>(null);
  if (file.type === 'image') return <img src={file.url} alt={file.name} loading="lazy" style={{ objectFit: fit }} />;
  if (failedUrl !== file.url) {
    return (
      <video
        src={file.url}
        aria-label={file.name}
        muted
        playsInline
        preload="metadata"
        style={{ objectFit: fit }}
        onError={() => setFailedUrl(file.url)}
      />
    );
  }
  return (
    <span className="adm-media-fallback">
      <Film aria-hidden="true" />
      <span>{file.name}</span>
      {!compact && <small>{text.videoUnplayable}</small>}
    </span>
  );
}
