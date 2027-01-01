import type { ReactNode } from 'react';
import { Loader2 } from 'lucide-react';

/** Placeholder of a view that is loading. */
export function LoadingPanel({ label }: { label: string }) {
  return (
    <p className="adm-status" role="status">
      <Loader2 className="adm-spin" aria-hidden="true" />
      {label}
    </p>
  );
}

interface MessagePanelProps {
  title: string;
  text?: string;
  /** Announces the message as an error. */
  alert?: boolean;
  /** Action that gets the administrator out of this state. */
  children?: ReactNode;
}

/** Message that takes the place of a view: an empty list, an error or a section that is not allowed. */
export function MessagePanel({ title, text, alert = false, children }: MessagePanelProps) {
  return (
    <div className="adm-message" role={alert ? 'alert' : undefined}>
      <h2>{title}</h2>
      {text && <p>{text}</p>}
      {children}
    </div>
  );
}
