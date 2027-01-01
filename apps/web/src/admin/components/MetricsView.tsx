import { type ReactNode, useState } from 'react';
import { Download } from 'lucide-react';
import { useAdminPreferences } from '../AdminPreferences';
import { errorText } from '../errorText';
import type { Formatter } from '../format';
import { useAdminResource } from '../hooks/useAdminResource';
import { RANGE_PRESETS, useMetricsRange } from '../hooks/useMetricsRange';
import { METRICS_COPY } from '../metricsCopy';
import { exportMetrics, type MetricsReport } from '../services/metricsApi';
import { PageSkeleton } from './PanelSkeleton';
import { MessagePanel } from './StatusPanel';

interface MetricsViewProps<T> {
  report: MetricsReport;
  title: string;
  text: string;
  format: Formatter;
  /** Filters of the report besides the dates. */
  query?: Record<string, string>;
  /** Controls of those filters. */
  filters?: ReactNode;
  isEmpty: (data: T) => boolean;
  emptyTitle: string;
  emptyText: string;
  children: (data: T) => ReactNode;
}

/** Frame of a metrics report: its filters, its export and its loading, empty and error states. */
export default function MetricsView<T extends { computed_at: number; timezone: string; demo?: boolean }>({
  report,
  title,
  text,
  format,
  query = {},
  filters,
  isEmpty,
  emptyTitle,
  emptyText,
  children,
}: MetricsViewProps<T>) {
  const { copy, locale } = useAdminPreferences();
  const labels = METRICS_COPY[locale];
  const range = useMetricsRange();
  const [exporting, setExporting] = useState(false);
  const [exportError, setExportError] = useState<unknown>(null);

  const search = new URLSearchParams({ from: range.from, to: range.to, ...query }).toString();
  const { data, error, loading, reload } = useAdminResource<T>(
    range.valid ? `/admin/metrics/${report}?${search}` : null,
  );

  const download = async () => {
    setExporting(true);
    setExportError(null);
    try {
      await exportMetrics(report, search, `riwi-${report}-${range.from}-${range.to}.csv`);
    } catch (failure) {
      setExportError(failure);
    }
    setExporting(false);
  };

  const renderBody = () => {
    if (!range.valid) return null;
    if (error) {
      return (
        <MessagePanel title={copy.loadFailed} text={errorText(error, copy)} alert>
          <div className="adm-actions">
            <button type="button" className="adm-button" onClick={reload}>{copy.retry}</button>
          </div>
        </MessagePanel>
      );
    }
    if (!data) return <PageSkeleton label={copy.loading} shape="report" hasHead={false} />;
    return (
      <div className="adm-report" aria-busy={loading}>
        {data.demo && <p className="adm-notice">{labels.demo}</p>}
        {isEmpty(data) ? <MessagePanel title={emptyTitle} text={emptyText} /> : children(data)}
        <p className="adm-footnote">{labels.updated(format.moment(data.computed_at, data.timezone))}</p>
      </div>
    );
  };

  return (
    <>
      <header className="adm-page-head">
        <div>
          <h1>{title}</h1>
          <p>{text}</p>
        </div>
        <button
          type="button"
          className="adm-button"
          disabled={!range.valid || exporting || !data || Boolean(error)}
          onClick={() => void download()}
        >
          <Download aria-hidden="true" />
          {exporting ? labels.exporting : labels.export}
        </button>
      </header>

      <div className="adm-filters" role="group" aria-label={labels.filters}>
        <div className="adm-segmented">
          {RANGE_PRESETS.map((days) => (
            <button key={days} type="button" aria-pressed={range.preset === days} onClick={() => range.setPreset(days)}>
              {labels.lastDays(days)}
            </button>
          ))}
        </div>
        <label className="adm-inline-field">
          {labels.from}
          <input type="date" value={range.from} max={range.to} onChange={(event) => range.setRange(event.target.value, range.to)} />
        </label>
        <label className="adm-inline-field">
          {labels.to}
          <input type="date" value={range.to} min={range.from} max={range.today} onChange={(event) => range.setRange(range.from, event.target.value)} />
        </label>
        {filters}
      </div>

      <div aria-live="polite">
        {!range.valid && <p className="adm-notice adm-notice-error">{labels.invalidRange}</p>}
        {exportError !== null && (
          <p className="adm-notice adm-notice-error">{labels.exportFailed} {errorText(exportError, copy)}</p>
        )}
      </div>

      {renderBody()}
    </>
  );
}
