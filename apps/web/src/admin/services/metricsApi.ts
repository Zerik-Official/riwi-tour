import { adminDownload } from './adminApi';

/** Data every metrics answer carries besides its numbers. */
interface MetricsEnvelope {
  /** First and last day of the range, as `YYYY-MM-DD`, in `timezone`. */
  from: string;
  to: string;
  timezone: string;
  /** Unix time, in seconds, of the last calculation. */
  computed_at: number;
  /** Whether the numbers are sample data. The panel always labels them. */
  demo?: boolean;
}

interface Conversion {
  opened: number;
  submitted: number;
  leads: number;
}

/** Answer of `GET /admin/metrics/experience` (#42). Rates go from 0 to 1 and are `null` when there is no data. */
export interface ExperienceMetrics extends MetricsEnvelope {
  /** Whether the breakdowns are hidden because the group has fewer than 5 sessions. */
  suppressed: boolean;
  totals: {
    sessions: number;
    unique_visitors: number;
    new_visitors: number;
    returning_visitors: number;
    active_seconds_avg: number | null;
    active_seconds_median: number | null;
    duration_seconds_avg: number | null;
    bounce_rate: number | null;
    completion_rate: number | null;
    resumed: number;
    restarted: number;
  };
  duration_buckets: { bucket: string; sessions: number }[];
  series: { start: string; sessions: number; unique_visitors: number }[];
  rooms: { room_id: string; visitors: number; seconds_avg: number; last_room: number }[] | null;
  computers: { device_id: string; opened: number; seconds_avg: number }[] | null;
  reliability: {
    load_failures: number;
    connections_lost_per_session: number | null;
    synthetic_exit_rate: number | null;
    clamped_heartbeats: number;
  };
  conversion: { web: Conversion; experience: Conversion };
}

/** Answer of `GET /admin/metrics/assistant` (#17). It never carries the text of a question. */
export interface AssistantMetrics extends MetricsEnvelope {
  totals: {
    chat_sessions: number;
    questions: number;
    answers: number;
    fallbacks: number;
    errors: number;
    helpful: number;
    not_helpful: number;
    link_clicks: number;
    form_starts: number;
    form_submissions: number;
    rate_limited: number;
    provider_failures: number;
    /** Share of the daily budget used today, from 0 to 1. */
    daily_budget_used: number;
  };
  outcomes: { answered: number; fallback: number; refused: number };
  fallback_reasons: { reason: string; count: number }[];
  /** Every approved knowledge entry, also the ones nobody needed. */
  knowledge: { kb_id: string; uses: number }[];
  series: {
    start: string;
    questions: number;
    latency_ms_avg: number | null;
    tokens: number;
    cost_usd: number;
  }[];
}

/** Metrics report that the backend can also export. */
export type MetricsReport = 'experience' | 'assistant';

/**
 * Downloads the CSV of a report. The backend writes the file with the same filters as the view, so both match.
 *
 * @param report The report to export.
 * @param query Filters of the view, as a query string.
 * @param fileName Name of the saved file.
 */
export async function exportMetrics(report: MetricsReport, query: string, fileName: string): Promise<void> {
  const response = await adminDownload(`/admin/metrics/${report}/export?${query}`);
  const url = URL.createObjectURL(await response.blob());
  const link = document.createElement('a');
  link.href = url;
  link.download = fileName;
  link.click();
  window.setTimeout(() => URL.revokeObjectURL(url), 10_000);
}
