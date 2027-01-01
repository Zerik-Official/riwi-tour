import { useAdminPreferences } from '../AdminPreferences';
import DailyChart from '../components/DailyChart';
import { BarList, Block, FactList, FigureStrip } from '../components/MetricBlocks';
import MetricsView from '../components/MetricsView';
import { createFormatter } from '../format';
import { METRICS_COPY } from '../metricsCopy';
import type { AssistantMetrics } from '../services/metricsApi';

const OUTCOMES = ['answered', 'fallback', 'refused'] as const;
const KNOWLEDGE_SHOWN = 8;

function averageLatency(series: AssistantMetrics['series']): number | null {
  let questions = 0;
  let total = 0;
  for (const day of series) {
    if (day.latency_ms_avg === null) continue;
    questions += day.questions;
    total += day.latency_ms_avg * day.questions;
  }
  return questions > 0 ? total / questions / 1000 : null;
}

/** Usage and quality of the fox assistant. The questions are not stored, so they cannot be shown. */
export default function AssistantMetricsPage() {
  const { locale } = useAdminPreferences();
  const labels = METRICS_COPY[locale];
  const text = labels.assistant;
  const format = createFormatter(locale, labels.noData);

  return (
    <MetricsView<AssistantMetrics>
      report="assistant"
      title={text.title}
      text={text.text}
      format={format}
      isEmpty={({ totals }) => totals.questions === 0 && totals.chat_sessions === 0}
      emptyTitle={text.emptyTitle}
      emptyText={text.emptyText}
    >
      {({ totals, outcomes, fallback_reasons: reasons, knowledge, series }) => {
        const ratings = totals.helpful + totals.not_helpful;
        const latency = averageLatency(series);
        const used = knowledge.filter(({ uses }) => uses > 0).sort((a, b) => b.uses - a.uses);
        const unused = knowledge.filter(({ uses }) => uses === 0).map(({ kb_id: id }) => id);
        const share = (count: number) => `${format.number(count)} (${format.percent(count / Math.max(1, totals.questions))})`;

        return (
          <>
            <FigureStrip
              figures={[
                {
                  label: text.questions,
                  value: format.number(totals.questions),
                  hint: text.questionsHint(format.number(totals.chat_sessions)),
                },
                {
                  label: text.answered,
                  value: format.percent(totals.questions > 0 ? totals.answers / totals.questions : null),
                  hint: text.answeredHint(format.number(totals.answers)),
                },
                {
                  label: text.helpful,
                  value: format.percent(ratings > 0 ? totals.helpful / ratings : null),
                  hint: text.helpfulHint(format.number(ratings)),
                },
                { label: text.latency, value: latency === null ? labels.noData : `${format.decimal(latency)} s` },
                { label: text.budget, value: format.percent(totals.daily_budget_used) },
              ]}
            />

            <div className="adm-blocks">
              <Block title={text.perDay} wide>
                <DailyChart
                  title={text.perDay}
                  points={series.map(({ start, questions }) => ({ start, value: questions }))}
                  format={format}
                  tableLabel={labels.byDay}
                  dayLabel={labels.day}
                />
              </Block>

              <Block title={text.outcomesTitle}>
                <BarList
                  items={[
                    ...OUTCOMES.map((outcome) => ({
                      key: outcome,
                      label: text.outcomes[outcome],
                      value: outcomes[outcome],
                      display: share(outcomes[outcome]),
                    })),
                    { key: 'error', label: text.errors, value: totals.errors, display: share(totals.errors) },
                  ]}
                />
              </Block>

              <Block title={text.reasonsTitle} text={text.reasonsText}>
                {reasons.length === 0 ? (
                  <p className="adm-hint">{text.reasonsEmpty}</p>
                ) : (
                  <BarList
                    items={reasons.map(({ reason, count }) => ({
                      key: reason,
                      label: text.reasons[reason] ?? reason,
                      value: count,
                      display: format.number(count),
                    }))}
                  />
                )}
              </Block>

              <Block title={text.knowledgeTitle}>
                <BarList
                  items={used.slice(0, KNOWLEDGE_SHOWN).map(({ kb_id: id, uses }) => ({
                    key: id,
                    label: id,
                    value: uses,
                    display: format.number(uses),
                  }))}
                />
                {unused.length > 0 && <p className="adm-hint">{text.unused(unused.join(', '))}</p>}
              </Block>

              <div className="adm-stack">
                <Block title={text.actionsTitle}>
                  <FactList
                    facts={[
                      [text.linkClicks, format.number(totals.link_clicks)],
                      [text.formStarts, format.number(totals.form_starts)],
                      [text.formSubmissions, format.number(totals.form_submissions)],
                    ]}
                  />
                </Block>
                <Block title={text.limitsTitle}>
                  <FactList
                    facts={[
                      [text.rateLimited, format.number(totals.rate_limited)],
                      [text.providerFailures, format.number(totals.provider_failures)],
                      [text.tokens, format.number(series.reduce((sum, day) => sum + day.tokens, 0))],
                      [text.cost, format.money(series.reduce((sum, day) => sum + day.cost_usd, 0))],
                    ]}
                  />
                </Block>
              </div>
            </div>
          </>
        );
      }}
    </MetricsView>
  );
}
