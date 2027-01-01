import type { ReactNode } from 'react';

interface Figure {
  label: string;
  value: string;
  hint?: string;
}

/** Main numbers of a report in one strip. */
export function FigureStrip({ figures }: { figures: Figure[] }) {
  return (
    <dl className="adm-figures">
      {figures.map(({ label, value, hint }) => (
        <div key={label}>
          <dt>{label}</dt>
          <dd>{value}</dd>
          {hint && <dd className="adm-hint">{hint}</dd>}
        </div>
      ))}
    </dl>
  );
}

interface BlockProps {
  title: string;
  text?: string;
  wide?: boolean;
  children: ReactNode;
}

/** Titled part of a report. */
export function Block({ title, text, wide = false, children }: BlockProps) {
  return (
    <section className={`adm-block ${wide ? 'adm-block-wide' : ''}`}>
      <h2>{title}</h2>
      {text && <p className="adm-hint">{text}</p>}
      {children}
    </section>
  );
}

interface BarItem {
  key: string;
  label: string;
  value: number;
  display: string;
  /** Extra detail shown under the label. */
  detail?: string;
}

/** Compares one measure between items. The value is always written, so the bar is only a visual aid. */
export function BarList({ items }: { items: BarItem[] }) {
  const top = Math.max(1, ...items.map(({ value }) => value));
  return (
    <ul className="adm-bars">
      {items.map(({ key, label, value, display, detail }) => (
        <li key={key}>
          <span>{label}</span>
          <strong>{display}</strong>
          <i aria-hidden="true"><b style={{ width: `${(value / top) * 100}%` }} /></i>
          {detail && <small>{detail}</small>}
        </li>
      ))}
    </ul>
  );
}

/** Short list of names and values. */
export function FactList({ facts }: { facts: [label: string, value: string][] }) {
  return (
    <dl className="adm-facts">
      {facts.map(([label, value]) => (
        <div key={label}>
          <dt>{label}</dt>
          <dd>{value}</dd>
        </div>
      ))}
    </dl>
  );
}

interface DataTableProps {
  columns: string[];
  rows: { key: string; cells: string[] }[];
}

/** Table whose first column names the row. */
export function DataTable({ columns, rows }: DataTableProps) {
  return (
    <div className="adm-table" tabIndex={0} role="group" aria-label={columns.join(', ')}>
      <table>
        <thead>
          <tr>{columns.map((column) => <th key={column} scope="col">{column}</th>)}</tr>
        </thead>
        <tbody>
          {rows.map(({ key, cells: [name, ...values] }) => (
            <tr key={key}>
              <th scope="row">{name}</th>
              {values.map((value, index) => <td key={columns[index + 1]}>{value}</td>)}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
