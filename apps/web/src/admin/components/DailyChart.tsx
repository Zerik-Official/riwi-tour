import { Area, AreaChart, CartesianGrid, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts';
import type { Formatter } from '../format';
import { DataTable } from './MetricBlocks';

interface DailyChartProps {
  title: string;
  points: { start: string; value: number }[];
  format: Formatter;
  tableLabel: string;
  dayLabel: string;
}

interface DayTooltipProps {
  active?: boolean;
  payload?: { payload?: { start: string; value: number } }[];
  format: Formatter;
}

function DayTooltip({ active, payload, format }: DayTooltipProps) {
  const point = payload?.[0]?.payload;
  if (!active || !point) return null;
  return (
    <p className="adm-tooltip">
      <strong>{format.number(point.value)}</strong> {format.day(point.start)}
    </p>
  );
}

/** One measure per day, with the same data in a table for those who cannot use the chart. */
export default function DailyChart({ title, points, format, tableLabel, dayLabel }: DailyChartProps) {
  return (
    <>
      <div className="adm-chart" role="img" aria-label={title}>
        <ResponsiveContainer width="100%" height="100%">
          <AreaChart data={points} margin={{ top: 8, right: 20, bottom: 0, left: -12 }} accessibilityLayer={false}>
            <CartesianGrid vertical={false} stroke="var(--adm-line)" />
            <XAxis
              dataKey="start"
              tickFormatter={format.day}
              minTickGap={32}
              tickLine={false}
              axisLine={{ stroke: 'var(--adm-line)' }}
              tick={{ fill: 'var(--adm-muted)', fontSize: 13 }}
            />
            <YAxis allowDecimals={false} tickLine={false} axisLine={false} width={52} tick={{ fill: 'var(--adm-muted)', fontSize: 13 }} />
            <Tooltip content={<DayTooltip format={format} />} cursor={{ stroke: 'var(--adm-muted)' }} />
            <Area
              dataKey="value"
              type="linear"
              stroke="var(--adm-mark)"
              strokeWidth={2}
              fill="var(--adm-mark)"
              fillOpacity={0.12}
              activeDot={{ r: 5, stroke: 'var(--adm-surface)', strokeWidth: 2 }}
              isAnimationActive={false}
            />
          </AreaChart>
        </ResponsiveContainer>
      </div>
      <details className="adm-details">
        <summary>{tableLabel}</summary>
        <DataTable
          columns={[dayLabel, title]}
          rows={points.map(({ start, value }) => ({ key: start, cells: [format.day(start), format.number(value)] }))}
        />
      </details>
    </>
  );
}
