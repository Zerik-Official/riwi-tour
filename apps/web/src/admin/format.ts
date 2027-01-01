import type { Locale } from '../types/analytics';

const BYTES_PER_MB = 1024 * 1024;

/** Formats the numbers of the panel in one language. A missing value becomes `empty`. */
export interface Formatter {
  number: (value: number) => string;
  decimal: (value: number | null) => string;
  percent: (share: number | null) => string;
  seconds: (value: number | null) => string;
  money: (usd: number) => string;
  /** Formats a file size. */
  bytes: (value: number) => string;
  /** Formats a `YYYY-MM-DD` day. */
  day: (date: string) => string;
  /** Formats a Unix time, in seconds, in a time zone. */
  moment: (time: number, timeZone: string) => string;
}

export function createFormatter(locale: Locale, empty: string): Formatter {
  const tag = locale === 'es' ? 'es-CO' : 'en-US';
  const number = new Intl.NumberFormat(tag);
  const decimal = new Intl.NumberFormat(tag, { maximumFractionDigits: 2 });
  const oneDecimal = new Intl.NumberFormat(tag, { maximumFractionDigits: 1 });
  const percent = new Intl.NumberFormat(tag, { style: 'percent', maximumFractionDigits: 1 });
  const money = new Intl.NumberFormat(tag, { style: 'currency', currency: 'USD', maximumFractionDigits: 2 });
  const day = new Intl.DateTimeFormat(tag, { day: 'numeric', month: 'short', timeZone: 'UTC' });

  return {
    number: (value) => number.format(value),
    decimal: (value) => (value === null ? empty : decimal.format(value)),
    percent: (share) => (share === null ? empty : percent.format(share)),
    seconds: (value) => {
      if (value === null) return empty;
      const total = Math.round(value);
      return total < 60 ? `${total} s` : `${Math.floor(total / 60)} min ${total % 60} s`;
    },
    money: (usd) => money.format(usd),
    bytes: (value) =>
      value < BYTES_PER_MB
        ? `${number.format(Math.ceil(value / 1024))} KB`
        : `${oneDecimal.format(value / BYTES_PER_MB)} MB`,
    day: (date) => day.format(new Date(`${date}T00:00:00Z`)),
    moment: (time, timeZone) =>
      new Intl.DateTimeFormat(tag, { dateStyle: 'medium', timeStyle: 'short', timeZone }).format(new Date(time * 1000)),
  };
}
