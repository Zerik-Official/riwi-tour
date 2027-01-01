import { useSearchParams } from 'react-router-dom';
import { useAdminPreferences } from '../AdminPreferences';
import DailyChart from '../components/DailyChart';
import { BarList, Block, DataTable, FactList, FigureStrip } from '../components/MetricBlocks';
import MetricsView from '../components/MetricsView';
import { createFormatter } from '../format';
import { METRICS_COPY } from '../metricsCopy';
import type { ExperienceMetrics } from '../services/metricsApi';

const DEVICES = ['', 'mobile', 'desktop'] as const;

/** Sessions, rooms, computers and conversion of the 3D experience. */
export default function ExperienceMetricsPage() {
  const { locale } = useAdminPreferences();
  const labels = METRICS_COPY[locale];
  const text = labels.experience;
  const format = createFormatter(locale, labels.noData);
  const [params, setParams] = useSearchParams();
  const device = DEVICES.find((option) => option === params.get('device')) ?? '';

  const selectDevice = (value: string) =>
    setParams(
      (current) => {
        if (value) current.set('device', value);
        else current.delete('device');
        return current;
      },
      { replace: true },
    );

  return (
    <MetricsView<ExperienceMetrics>
      report="experience"
      title={text.title}
      text={text.text}
      format={format}
      query={device ? { device_class: device } : undefined}
      filters={
        <label className="adm-inline-field">
          {text.device}
          <select value={device} onChange={(event) => selectDevice(event.target.value)}>
            {DEVICES.map((option) => <option key={option} value={option}>{text.devices[option]}</option>)}
          </select>
        </label>
      }
      isEmpty={({ totals }) => totals.sessions === 0}
      emptyTitle={text.emptyTitle}
      emptyText={text.emptyText}
    >
      {({ totals, series, rooms, computers, duration_buckets: buckets, conversion, reliability, suppressed }) => (
        <>
          <FigureStrip
            figures={[
              { label: text.sessions, value: format.number(totals.sessions) },
              {
                label: text.unique,
                value: format.number(totals.unique_visitors),
                hint: text.uniqueHint(format.number(totals.new_visitors), format.number(totals.returning_visitors)),
              },
              {
                label: text.active,
                value: format.seconds(totals.active_seconds_avg),
                hint: totals.active_seconds_median === null ? undefined : text.activeHint(format.seconds(totals.active_seconds_median)),
              },
              { label: text.completion, value: format.percent(totals.completion_rate) },
              { label: text.bounce, value: format.percent(totals.bounce_rate), hint: text.bounceHint },
            ]}
          />

          {suppressed && <p className="adm-notice">{text.suppressed}</p>}

          <div className="adm-blocks">
            <Block title={text.perDay} wide>
              <DailyChart
                title={text.perDay}
                points={series.map(({ start, sessions }) => ({ start, value: sessions }))}
                format={format}
                tableLabel={labels.byDay}
                dayLabel={labels.day}
              />
            </Block>

            {rooms && rooms.length > 0 && (
              <Block title={text.roomsTitle} text={text.roomsText}>
                <BarList
                  items={rooms.map((room) => ({
                    key: room.room_id,
                    label: text.rooms[room.room_id] ?? room.room_id,
                    value: room.visitors,
                    display: format.number(room.visitors),
                    detail: `${text.roomTime}: ${format.seconds(room.seconds_avg)}. ${text.lastRoom}: ${format.number(room.last_room)}.`,
                  }))}
                />
              </Block>
            )}

            <Block title={text.durationTitle}>
              <BarList
                items={buckets.map(({ bucket, sessions }) => ({
                  key: bucket,
                  label: text.buckets[bucket] ?? bucket,
                  value: sessions,
                  display: format.percent(sessions / totals.sessions),
                }))}
              />
            </Block>

            <Block title={text.conversionTitle}>
              <DataTable
                columns={[text.origin, text.opened, text.submitted, text.leads]}
                rows={(['web', 'experience'] as const).map((origin) => ({
                  key: origin,
                  cells: [
                    text.origins[origin],
                    format.number(conversion[origin].opened),
                    format.number(conversion[origin].submitted),
                    format.number(conversion[origin].leads),
                  ],
                }))}
              />
            </Block>

            {computers && (
              <Block title={text.computersTitle}>
                {computers.length === 0 ? (
                  <p className="adm-hint">{text.computersEmpty}</p>
                ) : (
                  <BarList
                    items={computers.map((computer) => ({
                      key: computer.device_id,
                      label: computer.device_id,
                      value: computer.opened,
                      display: format.number(computer.opened),
                      detail: `${text.roomTime}: ${format.seconds(computer.seconds_avg)}.`,
                    }))}
                  />
                )}
              </Block>
            )}

            <Block title={text.reliabilityTitle}>
              <FactList
                facts={[
                  [text.loadFailures, format.number(reliability.load_failures)],
                  [text.connectionsLost, format.decimal(reliability.connections_lost_per_session)],
                  [text.syntheticExits, format.percent(reliability.synthetic_exit_rate)],
                  [text.resumed, format.number(totals.resumed)],
                  [text.restarted, format.number(totals.restarted)],
                ]}
              />
            </Block>
          </div>
        </>
      )}
    </MetricsView>
  );
}
