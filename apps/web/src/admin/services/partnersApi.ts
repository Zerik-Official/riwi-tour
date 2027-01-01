import type { FileLimits } from '../files/inspectFile';
import { adminRequest } from './adminApi';

export interface Partner {
  id: string;
  name: string;
  website_url: string | null;
  /** Whether the experience shows it. */
  active: boolean;
  logo: { url: string; width: number; height: number; bytes: number };
}

/** Limits of the logos. They come from the backend and can change at any time. */
interface LogoLimits {
  formats: string[];
  max_bytes: number;
  min_side_px: number;
  max_side_px: number;
}

/** Answer of `GET /admin/partners` (#51). Every change answers with the whole list and its new revision. */
export interface PartnerList {
  revision: number;
  limits: LogoLimits;
  partners: Partner[];
}

/** Data of a partner that the administrator writes. */
export interface PartnerDraft {
  name: string;
  website_url: string;
}

const PARTNERS_PATH = '/admin/partners';

function partnerPath(id: string): string {
  return `${PARTNERS_PATH}/${encodeURIComponent(id)}`;
}

function logoForm(logo: File): FormData {
  const form = new FormData();
  form.append('logo', logo);
  return form;
}

export function toFileLimits({ formats, max_bytes, min_side_px, max_side_px }: LogoLimits): FileLimits {
  return { formats, maxBytes: max_bytes, minSide: min_side_px, maxSide: max_side_px };
}

export function createPartner({ name, website_url }: PartnerDraft, logo: File): Promise<PartnerList> {
  const form = logoForm(logo);
  form.append('name', name);
  if (website_url) form.append('website_url', website_url);
  return adminRequest(PARTNERS_PATH, { method: 'POST', form });
}

export function updatePartner(
  id: string,
  changes: Partial<Pick<Partner, 'name' | 'website_url' | 'active'>>,
): Promise<PartnerList> {
  return adminRequest(partnerPath(id), { method: 'PATCH', json: changes });
}

export function replaceLogo(id: string, logo: File): Promise<PartnerList> {
  return adminRequest(`${partnerPath(id)}/logo`, { method: 'PUT', form: logoForm(logo) });
}

/** Saves the order of the wall. `ids` has every partner, also the hidden ones. */
export function reorderPartners(ids: string[]): Promise<PartnerList> {
  return adminRequest(`${PARTNERS_PATH}/order`, { method: 'PUT', json: { ids } });
}

export function deletePartner(id: string): Promise<PartnerList> {
  return adminRequest(partnerPath(id), { method: 'DELETE' });
}
