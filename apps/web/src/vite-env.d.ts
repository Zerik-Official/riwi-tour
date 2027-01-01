/// <reference types="vite/client" />

interface ImportMetaEnv {
  /** Base URL of the backend, without a trailing slash. */
  readonly VITE_API_URL?: string;
  /** Public site key of the Cloudflare Turnstile widget. The secret key belongs to the backend only. */
  readonly VITE_TURNSTILE_SITE_KEY?: string;
  /** Version of the published privacy notice of the interest form. Without it the form is not offered. */
  readonly VITE_TERMS_VERSION?: string;
}
