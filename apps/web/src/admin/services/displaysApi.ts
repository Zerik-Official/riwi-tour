import { adminRequest } from './adminApi';

export type Power = 'on' | 'off';
export type ScreenFit = 'cover' | 'contain';

/** An uploaded image or video. */
export interface MediaFile {
  name: string;
  type: 'image' | 'video';
  url: string;
  bytes: number;
  width: number;
  height: number;
  duration_seconds?: number | null;
}

export interface MediaAsset extends MediaFile {
  id: string;
  /** Screens that show it. An asset in use cannot be deleted. */
  screen_ids: string[];
}

export interface ScreenContent extends MediaFile {
  media_id: string;
  fit: ScreenFit;
  loop: boolean;
}

export interface Computer {
  id: string;
  room: string;
  power: Power;
}

export interface Screen {
  id: string;
  kind: string;
  room: string;
  /** Computer that drives the screen, if any. */
  computer_id: string | null;
  power: Power;
  /** `off` also when the computer of the screen is off. The backend calculates it. */
  effective_power: Power;
  /** `null` when the experience shows its default content. */
  content: ScreenContent | null;
}

/** Catalog of `GET /admin/displays` (#34). Every change answers with the whole catalog and its new revision. */
export interface DisplayCatalog {
  revision: number;
  computers: Computer[];
  screens: Screen[];
}

/** What a screen will show. Without `media_id`, the experience uses its default content. */
export interface ContentDraft {
  media_id: string | null;
  fit: ScreenFit;
  loop: boolean;
}

/** The ids of the devices have slashes, which are part of the path. */
function devicePath(group: 'screens' | 'computers', id: string, property: string): string {
  return `/admin/${group}/${id.split('/').map(encodeURIComponent).join('/')}/${property}`;
}

export function setScreenPower(id: string, power: Power): Promise<DisplayCatalog> {
  return adminRequest(devicePath('screens', id, 'power'), { method: 'PUT', json: { power } });
}

export function setComputerPower(id: string, power: Power): Promise<DisplayCatalog> {
  return adminRequest(devicePath('computers', id, 'power'), { method: 'PUT', json: { power } });
}

export function setScreenContent(id: string, content: ContentDraft): Promise<DisplayCatalog> {
  return adminRequest(devicePath('screens', id, 'content'), { method: 'PUT', json: content });
}

export function uploadMedia(file: File): Promise<MediaAsset> {
  const form = new FormData();
  form.append('file', file);
  return adminRequest('/admin/media', { method: 'POST', form });
}

export function deleteMedia(id: string): Promise<void> {
  return adminRequest(`/admin/media/${encodeURIComponent(id)}`, { method: 'DELETE' });
}
