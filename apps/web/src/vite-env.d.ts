/// <reference types="vite/client" />

interface ImportMetaEnv {
  /** Public site key of the Cloudflare Turnstile widget. The secret key belongs to the backend only. */
  readonly VITE_TURNSTILE_SITE_KEY?: string;
}
