import { type FormEvent, useEffect, useRef, useState } from 'react';
import { ImageUp } from 'lucide-react';
import { useAdminPreferences } from '../../AdminPreferences';
import { errorText } from '../../errorText';
import { backendFileText, type FileLimits, FileRejection, inspectFile, limitsText, rejectionText } from '../../files/inspectFile';
import type { Formatter } from '../../format';
import type { PartnersCopy } from '../../partnersCopy';
import { ApiError, type FieldError } from '../../../services/http';
import {
  createPartner,
  type Partner,
  type PartnerDraft,
  type PartnerList,
  replaceLogo,
  updatePartner,
} from '../../services/partnersApi';
import AdminDialog from '../AdminDialog';
import FileButton from '../FileButton';

const WEBSITE_PATTERN = /^https?:\/\/[^\s/.]+\.[^\s]+$/i;
const FIELDS = ['name', 'website_url', 'logo'] as const;

type Field = (typeof FIELDS)[number];
type Errors = Partial<Record<Field, string>>;

interface PartnerDialogProps {
  /** Partner to edit, or `null` to add one. */
  partner: Partner | null;
  limits: FileLimits;
  text: PartnersCopy;
  format: Formatter;
  /** Receives every list the backend answers with, also when a later step fails. */
  onChange: (list: PartnerList) => void;
  onSaved: (name: string, list: PartnerList | null) => void;
  onClose: () => void;
}

/** Form to add or edit a partner. The logo is checked and shown before anything is sent. */
export default function PartnerDialog({ partner, limits, text, format, onChange, onSaved, onClose }: PartnerDialogProps) {
  const { copy } = useAdminPreferences();
  const form = useRef<HTMLFormElement>(null);
  const [draft, setDraft] = useState<PartnerDraft>({
    name: partner?.name ?? '',
    website_url: partner?.website_url ?? '',
  });
  const [logo, setLogo] = useState<{ file: File; url: string } | null>(null);
  const [errors, setErrors] = useState<Errors>({});
  const [failure, setFailure] = useState<string | null>(null);
  const [saving, setSaving] = useState(false);

  useEffect(() => () => {
    if (logo) URL.revokeObjectURL(logo.url);
  }, [logo]);

  /** After a rejected attempt, the focus goes to the first field with an error. */
  useEffect(() => {
    if (saving) return;
    const first = FIELDS.find((field) => errors[field]);
    if (first && first !== 'logo') form.current?.querySelector<HTMLElement>(`#partner-${first}`)?.focus();
  }, [errors, saving]);

  const chooseLogo = async (file: File) => {
    try {
      await inspectFile(file, [limits]);
      setLogo({ file, url: URL.createObjectURL(file) });
      setErrors(({ logo: _, ...rest }) => rest);
    } catch (error) {
      const reason = error instanceof FileRejection ? rejectionText(error, [limits], copy, format) : copy.files.damaged;
      setErrors((current) => ({ ...current, logo: reason }));
    }
  };

  const fieldText = (error: FieldError): string => {
    const reasons: Record<string, string | undefined> = {
      required: error.field === 'logo' ? text.errors.required.logo : text.errors.required.name,
      too_long: text.errors.too_long,
      already_used: text.errors.already_used,
      invalid_format: text.errors.invalid_format,
    };
    return backendFileText(error, [limits], copy) ?? reasons[error.code] ?? text.rejected;
  };

  const validate = ({ name, website_url: website }: PartnerDraft): Errors => ({
    ...(name ? {} : { name: text.errors.required.name }),
    ...(!website || WEBSITE_PATTERN.test(website) ? {} : { website_url: text.errors.invalid_format }),
    ...(partner || logo ? {} : { logo: text.errors.required.logo }),
  });

  /** Sends only what changed. Returns `null` when nothing did. */
  const send = async (values: PartnerDraft): Promise<PartnerList | null> => {
    if (!partner) return logo && createPartner(values, logo.file);
    let list: PartnerList | null = null;
    if (values.name !== partner.name || values.website_url !== (partner.website_url ?? '')) {
      list = await updatePartner(partner.id, { name: values.name, website_url: values.website_url || null });
      onChange(list);
    }
    return logo ? replaceLogo(partner.id, logo.file) : list;
  };

  const submit = async (event: FormEvent) => {
    event.preventDefault();
    const values = { name: draft.name.trim(), website_url: draft.website_url.trim() };
    const found = validate(values);
    setErrors(found);
    setFailure(null);
    if (Object.keys(found).length > 0) return;
    setSaving(true);
    try {
      onSaved(values.name, await send(values));
    } catch (error) {
      const fields = error instanceof ApiError
        ? error.fields.filter(({ field }) => FIELDS.includes(field as Field))
        : [];
      setErrors(Object.fromEntries(fields.map((item) => [item.field, fieldText(item)])));
      if (fields.length === 0) setFailure(errorText(error, copy));
      setSaving(false);
    }
  };

  const inputs = [
    { field: 'name', label: text.name, type: 'text', placeholder: undefined },
    { field: 'website_url', label: text.website, type: 'url', placeholder: text.websitePlaceholder },
  ] as const;
  const preview = logo?.url ?? partner?.logo.url;

  return (
    <AdminDialog title={partner ? text.editTitle(partner.name) : text.addTitle} locked={saving} onClose={onClose}>
      <form ref={form} noValidate className="adm-stack" onSubmit={(event) => void submit(event)}>
        {inputs.map(({ field, label, type, placeholder }, index) => (
          <div key={field} className="adm-field">
            <label htmlFor={`partner-${field}`}>{label}</label>
            <input
              id={`partner-${field}`}
              type={type}
              autoComplete="off"
              data-initial-focus={index === 0 ? '' : undefined}
              placeholder={placeholder}
              value={draft[field]}
              aria-invalid={Boolean(errors[field])}
              aria-describedby={errors[field] ? `partner-${field}-error` : undefined}
              onChange={(event) => setDraft({ ...draft, [field]: event.target.value })}
            />
            {errors[field] && <p id={`partner-${field}-error`} className="adm-field-error">{errors[field]}</p>}
          </div>
        ))}
        <div className="adm-field" role="group" aria-labelledby="partner-logo">
          <strong id="partner-logo">{text.logo}</strong>
          <div className="adm-partner-logo">
            {preview ? <img src={preview} alt={text.logoOf(draft.name || text.logo)} /> : <span>{text.noLogo}</span>}
          </div>
          <div className="adm-upload">
            <FileButton quiet accept={limits.formats.join(',')} disabled={saving} onPick={(file) => void chooseLogo(file)}>
              <ImageUp aria-hidden="true" />
              {preview ? text.replaceLogo : text.chooseLogo}
            </FileButton>
            {errors.logo && <p role="alert" className="adm-field-error">{errors.logo}</p>}
            <p className="adm-hint">{limitsText(limits, copy, format)} {text.transparentHint}</p>
          </div>
        </div>
        {failure && <p role="alert" className="adm-notice adm-notice-error">{failure}</p>}
        <div className="adm-actions adm-dialog-actions">
          <button type="button" className="adm-button adm-button-quiet" disabled={saving} onClick={onClose}>{copy.cancel}</button>
          <button type="submit" className="adm-button" disabled={saving}>{saving ? copy.saving : copy.save}</button>
        </div>
      </form>
    </AdminDialog>
  );
}
