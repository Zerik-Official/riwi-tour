export type Locale = 'es' | 'en';

export interface UtmParams {
  utm_source: string;
  utm_medium: string;
  utm_campaign: string;
}

export type RoomId =
  | 'fachada'
  | 'aula-desarrollo'
  | 'aula-ingles'
  | 'socioemocional'
  | 'zona-proyectos'
  | 'cierre';

export type AnalyticsEventType =
  | 'tour_started'
  | 'tour_completed'
  | 'tour_exited'
  | 'consent_accepted'
  | 'room_viewed'
  | 'cta_coder_clicked'
  | 'cta_business_clicked';

export interface AnalyticsEvent {
  type: AnalyticsEventType;
  /** ISO timestamp */
  at: string;
  utm: UtmParams;
  roomId?: RoomId;
  metadata?: Record<string, string | number | boolean>;
}
