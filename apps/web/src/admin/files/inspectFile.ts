import type { AdminCopy } from '../adminCopy';
import type { Formatter } from '../format';
import type { FieldError } from '../../services/http';
import { readTheora } from './theoraVideo';

/** Limits of the files of one field. */
export interface FileLimits {
  /** Accepted MIME types. */
  formats: readonly string[];
  maxBytes: number;
  maxSide?: number;
  minSide?: number;
  maxSeconds?: number;
}

/** Rule that a file did not meet. */
export type FileRule = 'type' | 'weight' | 'minSide' | 'maxSide' | 'duration' | 'damaged';

export interface FileDetails {
  type: string;
  bytes: number;
  width: number;
  height: number;
  durationSeconds?: number;
}

/** A file that was rejected before its upload. */
export class FileRejection extends Error {
  constructor(
    readonly rule: FileRule,
    /** Limits that were applied, or `null` when the format is not accepted at all. */
    readonly limits: FileLimits | null = null,
  ) {
    super(rule);
    this.name = 'FileRejection';
  }
}

const SIGNATURE_BYTES = 12;

/** First bytes of every format the panel knows. The extension and the declared type can be wrong. */
const SIGNATURES: readonly { type: string; pattern: RegExp }[] = [
  { type: 'image/png', pattern: /^\x89PNG\r\n\x1a\n/ },
  { type: 'image/jpeg', pattern: /^\xff\xd8\xff/ },
  { type: 'image/webp', pattern: /^RIFF[\s\S]{4}WEBP/ },
  { type: 'video/ogg', pattern: /^OggS/ },
];

async function detectType(file: File): Promise<string | null> {
  const bytes = new Uint8Array(await file.slice(0, SIGNATURE_BYTES).arrayBuffer());
  const text = String.fromCharCode(...bytes);
  return SIGNATURES.find(({ pattern }) => pattern.test(text))?.type ?? null;
}

async function readDetails(file: File, type: string): Promise<FileDetails | null> {
  if (type.startsWith('video/')) {
    const video = readTheora(await file.arrayBuffer());
    return video && { type, bytes: file.size, ...video };
  }
  const image = await createImageBitmap(file).catch(() => null);
  if (!image) return null;
  const details = { type, bytes: file.size, width: image.width, height: image.height };
  image.close();
  return details;
}

/**
 * Checks a file in the browser, so a wrong one is never uploaded. The backend checks it again.
 *
 * @param file The chosen file.
 * @param accepted Limits of each group of formats.
 * @returns What the file contains.
 * @throws {FileRejection} With the first rule that the file does not meet.
 */
export async function inspectFile(file: File, accepted: readonly FileLimits[]): Promise<FileDetails> {
  const type = await detectType(file);
  const limits = accepted.find(({ formats }) => type !== null && formats.includes(type));
  if (!type || !limits) throw new FileRejection('type');
  if (file.size > limits.maxBytes) throw new FileRejection('weight', limits);
  const details = await readDetails(file, type);
  if (!details) throw new FileRejection('damaged', limits);

  const { maxSide = Infinity, minSide = 0, maxSeconds = Infinity } = limits;
  if (Math.max(details.width, details.height) > maxSide) throw new FileRejection('maxSide', limits);
  if (Math.min(details.width, details.height) < minSide) throw new FileRejection('minSide', limits);
  if ((details.durationSeconds ?? 0) > maxSeconds) throw new FileRejection('duration', limits);
  return details;
}

const FORMAT_NAMES: Record<string, string> = {
  'image/png': 'PNG',
  'image/jpeg': 'JPEG',
  'image/webp': 'WebP',
  'video/ogg': 'Ogg Theora (.ogv)',
};

function formatNames(accepted: readonly FileLimits[]): string {
  return accepted.flatMap(({ formats }) => formats.map((type) => FORMAT_NAMES[type] ?? type)).join(', ');
}

/** Explains which rule a file did not meet, with the limit in use. */
export function rejectionText(
  { rule, limits }: FileRejection,
  accepted: readonly FileLimits[],
  copy: AdminCopy,
  format: Formatter,
): string {
  const text = copy.files;
  const names = formatNames(accepted);
  if (!limits) return text.type(names);
  switch (rule) {
    case 'type': return text.type(names);
    case 'weight': return text.weight(format.bytes(limits.maxBytes));
    case 'minSide': return text.minSide(limits.minSide ?? 0);
    case 'maxSide': return text.maxSide(limits.maxSide ?? 0);
    case 'duration': return text.duration(limits.maxSeconds ?? 0);
    case 'damaged': return text.damaged;
  }
}

/** Describes the limits of one group of formats in a sentence. */
export function limitsText(limits: FileLimits, copy: AdminCopy, format: Formatter): string {
  const { files } = copy;
  const sides = limits.minSide && limits.maxSide
    ? files.sideRange(limits.minSide, limits.maxSide)
    : limits.maxSide && files.sideLimit(limits.maxSide);
  const parts = [
    files.weightLimit(format.bytes(limits.maxBytes)),
    sides,
    limits.maxSeconds && files.durationLimit(limits.maxSeconds),
  ];
  return `${formatNames([limits])}: ${parts.filter(Boolean).join(', ')}.`;
}

/** Explains a file that the backend rejected, or returns `null` when the code is not about the file. */
export function backendFileText({ code }: FieldError, accepted: readonly FileLimits[], copy: AdminCopy): string | null {
  if (code === 'invalid_type') return copy.files.type(formatNames(accepted));
  if (code === 'too_large') return copy.files.tooLarge;
  if (code === 'invalid_dimensions') return copy.files.dimensions;
  return null;
}
