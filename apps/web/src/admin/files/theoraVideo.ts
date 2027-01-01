/** Properties of a Theora video, the only video format the experience plays. */
export interface TheoraInfo {
  width: number;
  height: number;
  durationSeconds: number;
}

const PAGE_HEADER_BYTES = 27;
const THEORA_IDENTIFIER = '\u0080theora';
const IDENTIFICATION_BYTES = 42;
const NO_GRANULE = -1n;

interface Stream extends Omit<TheoraInfo, 'durationSeconds'> {
  serial: number;
  secondsPerFrame: number;
  /** Bits of the granule position that count the frames since the last keyframe. */
  keyframeShift: bigint;
}

function readText(view: DataView, offset: number, length: number): string {
  return String.fromCharCode(...new Uint8Array(view.buffer, offset, length));
}

/** Reads the identification header of a stream, or returns `null` when it is not a Theora stream. */
function readStream(view: DataView, serial: number, packet: number): Stream | null {
  if (packet + IDENTIFICATION_BYTES > view.byteLength) return null;
  if (readText(view, packet, THEORA_IDENTIFIER.length) !== THEORA_IDENTIFIER) return null;
  const frameRate = view.getUint32(packet + 22);
  if (frameRate === 0) return null;
  return {
    serial,
    width: view.getUint32(packet + 13) & 0xffffff,
    height: view.getUint32(packet + 16) & 0xffffff,
    secondsPerFrame: view.getUint32(packet + 26) / frameRate,
    keyframeShift: BigInt((view.getUint16(packet + 40) >> 5) & 0x1f),
  };
}

/**
 * Reads the size and the duration of an Ogg Theora video from its pages. Most browsers no longer decode Theora, so a
 * `<video>` element cannot be asked for them.
 *
 * @returns The properties, or `null` when the file has no readable Theora stream.
 */
export function readTheora(buffer: ArrayBuffer): TheoraInfo | null {
  const view = new DataView(buffer);
  let stream: Stream | null = null;
  let lastGranule = NO_GRANULE;

  for (let page = 0; page + PAGE_HEADER_BYTES <= view.byteLength; ) {
    if (readText(view, page, 4) !== 'OggS') return null;
    const segments = view.getUint8(page + 26);
    const body = page + PAGE_HEADER_BYTES + segments;
    if (body > view.byteLength) break;
    const serial = view.getUint32(page + 14, true);
    stream ??= readStream(view, serial, body);
    const granule = view.getBigInt64(page + 6, true);
    if (stream?.serial === serial && granule !== NO_GRANULE) lastGranule = granule;
    page = new Uint8Array(buffer, page + PAGE_HEADER_BYTES, segments).reduce((end, size) => end + size, body);
  }

  if (!stream || lastGranule === NO_GRANULE) return null;
  const sinceKeyframe = lastGranule & ((1n << stream.keyframeShift) - 1n);
  const frames = Number((lastGranule >> stream.keyframeShift) + sinceKeyframe);
  return { width: stream.width, height: stream.height, durationSeconds: frames * stream.secondsPerFrame };
}
