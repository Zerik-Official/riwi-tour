import { useEffect, useMemo, useState } from 'react';
import {
  Clock3,
  Download,
  Eye,
  Flag,
  Loader2,
  MapPin,
  Share2,
  ShieldCheck,
  TrendingDown,
  TrendingUp,
} from 'lucide-react';
import {
  Bar,
  BarChart,
  CartesianGrid,
  Cell,
  Legend,
  Pie,
  PieChart,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import { RANGE_LABELS, getMockMetrics } from '../data/mockMetrics';
import { fetchMetrics } from '../services/api';
import type { DateRange, MetricsDataset } from '../types/analytics';

function fmtInt(n: number): string {
  return n.toLocaleString('es-CO');
}

function deltaBadge(pct: number) {
  const up = pct >= 0;
  const Icon = up ? TrendingUp : TrendingDown;
  return (
    <span
      className={`inline-flex items-center gap-1 rounded-full px-2 py-0.5 text-xs font-bold ${
        up ? 'bg-emerald-500/10 text-emerald-600' : 'bg-rose-500/10 text-rose-600'
      }`}
    >
      <Icon className="h-3.5 w-3.5" />
      {up ? '+' : ''}
      {pct.toFixed(1).replace('.', ',')}%
    </span>
  );
}

interface FunnelTooltipEntry {
  payload?: {
    shortName?: string;
    reachPct?: number;
    visitors?: number;
    avgSeconds?: number;
  };
}

function FunnelTooltip({ active, payload }: { active?: boolean; payload?: FunnelTooltipEntry[] }) {
  if (!active || !payload?.length || !payload[0].payload) return null;
  const d = payload[0].payload;
  return (
    <div className="rounded-xl border border-[#dee2e6] bg-white px-3.5 py-2.5 text-sm shadow-[0_12px_32px_rgba(23,30,74,0.14)]">
      <p className="font-bold text-[#1d2125]">{d.shortName}</p>
      <p className="text-[#697077]">
        Alcance: <span className="font-semibold text-[#1d2125]">{d.reachPct}%</span> · {fmtInt(d.visitors ?? 0)} visitas
      </p>
      <p className="text-[#697077]">
        Tiempo promedio: <span className="font-semibold text-[#6b5cff]">{d.avgSeconds} s</span>
      </p>
    </div>
  );
}

function exportCsv(data: MetricsDataset) {
  const rows: string[][] = [];
  const esc = (v: string | number) => `"${String(v).replace(/"/g, '""')}"`;
  const push = (...cells: Array<string | number>) => rows.push(cells.map(esc));

  push('RIWI Barranquilla — Experiencia Inmersiva 3D · Reporte de métricas');
  push('Rango', RANGE_LABELS[data.range]);
  push('Generado', data.generatedAt);
  push('');
  push('KPIS');
  push('Indicador', 'Valor');
  push('Visitas únicas', data.kpis.uniqueVisits);
  push('Variación visitas (%)', data.kpis.visitsDeltaPct);
  push('Tiempo promedio de recorrido', data.kpis.avgDurationSecondsLabel);
  push('Tiempo promedio (segundos)', data.kpis.avgDurationSeconds);
  push('Tasa de finalización (%)', data.kpis.completionRatePct);
  push('Canal principal', `${data.kpis.topChannel} — ${data.kpis.topChannelSharePct}%`);
  push('');
  push('EMBUDO POR SALA');
  push('Sala', 'Alcance (%)', 'Visitas', 'Tiempo promedio (s)');
  data.funnel.forEach((f) => push(f.shortName, f.reachPct, f.visitors, f.avgSeconds));
  push('');
  push('TRAFICO POR UTM_SOURCE');
  push('Canal', 'utm_source', 'Participación (%)', 'Visitas');
  data.traffic.forEach((t) => push(t.source, t.utmSource, t.sharePct, t.visits));
  push('');
  push('INTERACCION GEOGRAFICA (sin IPs completas — Ley 1581 de 2012)');
  push('Ciudad', 'Departamento', 'Visitas', 'Tiempo promedio', '% Finalización');
  data.geo.forEach((g) => push(g.city, g.department, g.visits, g.avgTime, g.completionPct));

  const csv = '﻿' + rows.map((r) => r.join(';')).join('\n');
  const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = `riwi-metricas-${data.range}.csv`;
  document.body.appendChild(a);
  a.click();
  a.remove();
  URL.revokeObjectURL(url);
}

const card = 'rounded-2xl border border-[#e2e3e7] bg-white shadow-[0_12px_32px_rgba(23,30,74,0.04)]';

export default function AdminDashboard() {
  const [range, setRange] = useState<DateRange>('30d');
  const [data, setData] = useState<MetricsDataset>(() => getMockMetrics('30d'));
  const [loading, setLoading] = useState(false);

  useEffect(() => {
    let cancelled = false;
    setLoading(true);
    fetchMetrics(range)
      .then((d) => {
        if (!cancelled) setData(d);
      })
      .finally(() => {
        if (!cancelled) setLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, [range]);

  const kpis = useMemo(
    () => [
      {
        label: 'Visitas únicas',
        value: fmtInt(data.kpis.uniqueVisits),
        icon: Eye,
        badge: deltaBadge(data.kpis.visitsDeltaPct),
        sub: 'vs. período anterior',
      },
      {
        label: 'Tiempo promedio de recorrido',
        value: data.kpis.avgDurationSecondsLabel,
        icon: Clock3,
        badge: (
          <span className="inline-flex items-center rounded-full bg-[#e1deff] px-2 py-0.5 text-xs font-bold text-[#5849eb]">
            Meta 4–6 min ✓
          </span>
        ),
        sub: `${data.kpis.avgDurationSeconds} segundos`,
      },
      {
        label: 'Tasa de finalización del tour',
        value: `${String(data.kpis.completionRatePct).replace('.', ',')}%`,
        icon: Flag,
        badge: deltaBadge(data.kpis.completionDeltaPt),
        sub: 'llegaron a la sala de cierre',
      },
      {
        label: 'Canal principal de adquisición',
        value: `${data.kpis.topChannel} — ${data.kpis.topChannelSharePct}%`,
        icon: Share2,
        badge: (
          <span className="inline-flex items-center rounded-full bg-[#e1deff] px-2 py-0.5 text-xs font-bold text-[#5849eb]">
            utm_source
          </span>
        ),
        sub: 'según parámetros UTM capturados',
      },
    ],
    [data],
  );

  const funnelChart = data.funnel.map((f) => ({
    name: f.shortName,
    visitors: f.visitors,
    alcance: f.reachPct,
    avgSeconds: f.avgSeconds,
  }));

  return (
    <div className="mx-auto max-w-7xl font-sans text-[#1d2125]">
        <p className="mb-4 w-fit rounded-full bg-[#e1deff] px-3 py-1 text-xs font-bold text-[#5849eb]">
          Datos de demostración (mock)
        </p>
        <div className="flex flex-wrap items-end justify-between gap-4">
          <div>
            <p className="text-[9px] font-extrabold tracking-[1.8px] text-[#6b5cff]">COORDINACIÓN REGIONAL</p>
            <h1 className="mt-1 text-[color:var(--adm-text)] text-2xl font-bold tracking-[-0.03em] sm:text-[32px]">
              Métricas de la Experiencia 3D
            </h1>
            <p className="mt-1 text-sm text-[#697077]">
              Actualizado {new Date(data.generatedAt).toLocaleString('es-CO')}
            </p>
          </div>

          <div className="flex flex-wrap items-center gap-2.5">
            <div className="flex rounded-full border border-[#dee2e6] bg-white p-1" role="group" aria-label="Filtro de fechas">
              {(Object.keys(RANGE_LABELS) as DateRange[]).map((r) => (
                <button
                  key={r}
                  type="button"
                  onClick={() => setRange(r)}
                  aria-pressed={range === r}
                  className={`min-h-[40px] rounded-full px-3.5 text-xs font-bold transition sm:text-sm ${
                    range === r ? 'bg-[#6b5cff] text-white shadow-[0_8px_20px_rgba(107,92,255,0.35)]' : 'text-[#697077] hover:text-[#171e4a]'
                  }`}
                >
                  {RANGE_LABELS[r]}
                </button>
              ))}
            </div>
            <button
              type="button"
              onClick={() => exportCsv(data)}
              className="inline-flex min-h-[48px] items-center gap-2 rounded-full bg-[#6b5cff] px-5 text-sm font-bold text-white shadow-[0_10px_24px_rgba(107,92,255,0.35)] transition hover:-translate-y-0.5 hover:bg-[#5849eb]"
            >
              <Download className="h-4 w-4" />
              Exportar CSV
            </button>
          </div>
        </div>

        {loading && (
          <p className="mt-4 flex items-center gap-2 text-sm text-[#697077]">
            <Loader2 className="h-4 w-4 animate-spin text-[#6b5cff]" /> Cargando métricas…
          </p>
        )}

        <section className="mt-7 grid gap-4 sm:grid-cols-2 xl:grid-cols-4" aria-label="Indicadores principales">
          {kpis.map((kpi) => (
            <article key={kpi.label} className={`${card} p-5`}>
              <div className="flex items-center justify-between gap-2">
                <span className="flex h-[42px] w-[42px] items-center justify-center rounded-[10px] bg-[#e1deff] text-[#6b5cff]">
                  <kpi.icon className="h-5 w-5" />
                </span>
                {kpi.badge}
              </div>
              <p className="mt-4 text-[28px] font-extrabold leading-none tracking-[-0.03em] text-[#1d2125]">{kpi.value}</p>
              <p className="mt-2 text-sm font-semibold text-[#1d2125]/90">{kpi.label}</p>
              <p className="mt-0.5 text-xs text-[#697077]">{kpi.sub}</p>
            </article>
          ))}
        </section>

        <section className="mt-6 grid gap-6 lg:grid-cols-5">
          <article className={`${card} p-5 sm:p-6 lg:col-span-3`}>
            <h2 className="text-lg font-bold tracking-[-0.02em]">Embudo de espacios y abandono por sala</h2>
            <p className="mt-1 text-sm text-[#697077]">
              Visitantes que llegaron a cada una de las 6 salas. Pasa el cursor para ver el tiempo
              promedio en segundos.
            </p>
            <div className="mt-5 h-[320px] w-full">
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={funnelChart} layout="vertical" margin={{ top: 4, right: 16, left: 8, bottom: 4 }}>
                  <CartesianGrid strokeDasharray="3 3" stroke="#e5e7ec" horizontal={false} />
                  <XAxis type="number" tick={{ fill: '#697077', fontSize: 12 }} axisLine={{ stroke: '#dee2e6' }} tickLine={false} />
                  <YAxis
                    type="category"
                    dataKey="name"
                    width={108}
                    tick={{ fill: '#1d2125', fontSize: 12, fontWeight: 600 }}
                    axisLine={false}
                    tickLine={false}
                  />
                  <Tooltip content={<FunnelTooltip />} cursor={{ fill: 'rgba(107,92,255,0.08)' }} />
                  <Legend wrapperStyle={{ color: '#697077', fontSize: 12 }} />
                  <Bar dataKey="visitors" name="Visitas únicas" fill="#6b5cff" radius={[0, 8, 8, 0]} barSize={22} />
                  <Bar dataKey="alcance" name="Alcance (%)" fill="#aaa2ff" radius={[0, 8, 8, 0]} barSize={22} />
                </BarChart>
              </ResponsiveContainer>
            </div>
            <p className="mt-3 text-xs leading-relaxed text-[#697077]">
              El mayor abandono ocurre entre Fachada y Aula de Desarrollo; el 68,5% completa hasta
              Cierre y Empleabilidad.
            </p>
          </article>

          <article className={`${card} p-5 sm:p-6 lg:col-span-2`}>
            <h2 className="text-lg font-bold tracking-[-0.02em]">Tráfico por red social y códigos QR</h2>
            <p className="mt-1 text-sm text-[#697077]">Distribución por utm_source de la visita.</p>
            <div className="mt-4 h-[260px] w-full">
              <ResponsiveContainer width="100%" height="100%">
                <PieChart>
                  <Pie
                    data={data.traffic}
                    dataKey="visits"
                    nameKey="source"
                    innerRadius={62}
                    outerRadius={98}
                    paddingAngle={3}
                    strokeWidth={0}
                  >
                    {data.traffic.map((slice) => (
                      <Cell key={slice.utmSource} fill={slice.color} />
                    ))}
                  </Pie>
                  <Tooltip
                    formatter={(value: number, name: string) => [`${fmtInt(value)} visitas`, name]}
                    contentStyle={{
                      backgroundColor: '#171e4a',
                      border: '1px solid #171e4a',
                      borderRadius: 12,
                      color: '#FFFFFF',
                      fontSize: 13,
                    }}
                  />
                </PieChart>
              </ResponsiveContainer>
            </div>
            <ul className="mt-1 space-y-1.5">
              {data.traffic.map((slice) => (
                <li key={slice.utmSource} className="flex items-center justify-between text-sm">
                  <span className="inline-flex items-center gap-2 text-[#1d2125]/90">
                    <span className="h-2.5 w-2.5 rounded-full" style={{ backgroundColor: slice.color }} />
                    {slice.source}
                    <span className="font-mono text-[11px] text-[#697077]">({slice.utmSource})</span>
                  </span>
                  <span className="font-bold">{slice.sharePct}%</span>
                </li>
              ))}
            </ul>
          </article>
        </section>

        <section className={`${card} mt-6 overflow-hidden`}>
          <div className="flex items-center gap-2.5 border-b border-[#ececf0] px-5 py-4 sm:px-6">
            <MapPin className="h-5 w-5 text-[#6b5cff]" />
            <h2 className="text-lg font-bold tracking-[-0.02em]">Interacción geográfica</h2>
          </div>
          <div className="overflow-x-auto">
            <table className="w-full min-w-[560px] text-left text-sm">
              <thead>
                <tr className="border-b border-[#ececf0] text-xs uppercase tracking-wide text-[#697077]">
                  <th scope="col" className="px-5 py-3 font-semibold sm:px-6">Ciudad / Departamento</th>
                  <th scope="col" className="px-4 py-3 font-semibold">Visitas</th>
                  <th scope="col" className="px-4 py-3 font-semibold">Tiempo promedio</th>
                  <th scope="col" className="px-5 py-3 font-semibold sm:px-6">% Finalización</th>
                </tr>
              </thead>
              <tbody>
                {data.geo.map((row) => (
                  <tr key={`${row.city}-${row.department}`} className="border-b border-[#f0f0f3] last:border-0 hover:bg-[#f8f9fa]">
                    <td className="px-5 py-3.5 sm:px-6">
                      <span className="font-semibold text-[#1d2125]">{row.city}</span>
                      <span className="text-[#697077]"> · {row.department}</span>
                    </td>
                    <td className="px-4 py-3.5 font-semibold">{fmtInt(row.visits)}</td>
                    <td className="px-4 py-3.5 text-[#1d2125]/85">{row.avgTime} min</td>
                    <td className="px-5 py-3.5 sm:px-6">
                      <span className="inline-flex items-center gap-2.5">
                        <span className="h-1.5 w-20 overflow-hidden rounded-full bg-[#eef0f3]">
                          <span
                            className="block h-full rounded-full bg-gradient-to-r from-[#6b5cff] to-[#aaa2ff]"
                            style={{ width: `${row.completionPct}%` }}
                          />
                        </span>
                        <span className="font-bold">{String(row.completionPct).replace('.', ',')}%</span>
                      </span>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <p className="flex items-start gap-2 border-t border-[#ececf0] bg-[#f8f9fa] px-5 py-3.5 text-xs leading-relaxed text-[#697077] sm:px-6">
            <ShieldCheck className="mt-0.5 h-4 w-4 shrink-0 text-emerald-500" />
            Datos geolocalizados a nivel de ciudad sin almacenar direcciones IP completas
            (Cumplimiento Ley 1581 de 2012).
          </p>
        </section>

        <p className="mt-6 pb-4 text-center text-xs text-[#697077]/80">
          RIWI · Sede Barranquilla — Calle 40 #46-223 · Panel interno de coordinación regional
        </p>
    </div>
  );
}
