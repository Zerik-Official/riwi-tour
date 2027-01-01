import { useSearchParams } from 'react-router-dom';

/** Days are those of the campus, as the metrics contract asks. */
const CAMPUS_TIME_ZONE = 'America/Bogota';
const DATE_PATTERN = /^\d{4}-\d{2}-\d{2}$/;
const DAY_MS = 86_400_000;

/** Lengths, in days, of the ranges offered with one click. */
export const RANGE_PRESETS = [7, 30, 90] as const;
const DEFAULT_DAYS = 30;

export interface MetricsRange {
  from: string;
  to: string;
  /** Today at the campus. No later day can be chosen. */
  today: string;
  /** Preset that matches the range, or `null` for a custom one. */
  preset: number | null;
  valid: boolean;
  setRange: (from: string, to: string) => void;
  setPreset: (days: number) => void;
}

function isDate(value: string | null): value is string {
  return value !== null && DATE_PATTERN.test(value) && !Number.isNaN(Date.parse(value));
}

function daysBefore(date: string, days: number): string {
  return new Date(Date.parse(date) - days * DAY_MS).toISOString().slice(0, 10);
}

/** Date range of a metrics view. It lives in the URL, so a view can be reloaded, shared and kept between sections. */
export function useMetricsRange(): MetricsRange {
  const [params, setParams] = useSearchParams();
  const today = new Intl.DateTimeFormat('en-CA', { timeZone: CAMPUS_TIME_ZONE }).format(new Date());
  const from = params.get('from') ?? daysBefore(today, DEFAULT_DAYS - 1);
  const to = params.get('to') ?? today;

  const setRange = (nextFrom: string, nextTo: string) =>
    setParams(
      (current) => {
        current.set('from', nextFrom);
        current.set('to', nextTo);
        return current;
      },
      { replace: true },
    );

  return {
    from,
    to,
    today,
    preset: to === today ? (RANGE_PRESETS.find((days) => daysBefore(today, days - 1) === from) ?? null) : null,
    valid: isDate(from) && isDate(to) && from <= to && to <= today,
    setRange,
    setPreset: (days) => setRange(daysBefore(today, days - 1), today),
  };
}
