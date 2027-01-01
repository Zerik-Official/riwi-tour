import { useState } from 'react';
import { Upload } from 'lucide-react';
import { useAdminPreferences } from '../../AdminPreferences';
import { errorText } from '../../errorText';
import { backendFileText, type FileLimits, FileRejection, inspectFile, limitsText, rejectionText } from '../../files/inspectFile';
import type { Formatter } from '../../format';
import type { ScreensCopy } from '../../screensCopy';
import { ApiError } from '../../../services/http';
import { type MediaAsset, uploadMedia } from '../../services/displaysApi';
import FileButton from '../FileButton';

const MB = 1024 * 1024;

/** Limits of the screen files, from the contract of #34. The backend does not publish them. */
const MEDIA_LIMITS: readonly FileLimits[] = [
  { formats: ['image/png', 'image/jpeg', 'image/webp'], maxBytes: 2 * MB, maxSide: 2048 },
  { formats: ['video/ogg'], maxBytes: 20 * MB, maxSeconds: 60 },
];
const ACCEPT = '.png,.jpg,.jpeg,.webp,.ogv';

interface MediaUploadProps {
  text: ScreensCopy;
  format: Formatter;
  quiet?: boolean;
  onUploaded: (asset: MediaAsset) => void;
}

/** Uploads a file for the screens after checking it in the browser. */
export default function MediaUpload({ text, format, quiet, onUploaded }: MediaUploadProps) {
  const { copy } = useAdminPreferences();
  const [uploading, setUploading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const explain = (failure: unknown): string => {
    if (failure instanceof FileRejection) return rejectionText(failure, MEDIA_LIMITS, copy, format);
    const field = failure instanceof ApiError ? failure.fields[0] : undefined;
    const reason = field && backendFileText(field, MEDIA_LIMITS, copy);
    return reason ?? `${text.uploadFailed} ${errorText(failure, copy)}`;
  };

  const upload = async (file: File) => {
    setUploading(true);
    setError(null);
    try {
      await inspectFile(file, MEDIA_LIMITS);
      onUploaded(await uploadMedia(file));
    } catch (failure) {
      setError(explain(failure));
    }
    setUploading(false);
  };

  return (
    <div className="adm-upload">
      <FileButton accept={ACCEPT} quiet={quiet} disabled={uploading} onPick={(file) => void upload(file)}>
        <Upload aria-hidden="true" />
        {uploading ? text.uploading : text.upload}
      </FileButton>
      <ul className="adm-hint">
        {MEDIA_LIMITS.map((limits) => <li key={limits.formats[0]}>{limitsText(limits, copy, format)}</li>)}
      </ul>
      {error && <p role="alert" className="adm-field-error">{error}</p>}
    </div>
  );
}
