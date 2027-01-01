# Aplicación web

La cara pública de RIWI Tour: una landing en español e inglés, el asistente zorrito, el aviso de consentimiento, el visor a pantalla completa que aloja el tour 3D y el panel de analítica. Es 100% client-side y funciona sin backend, con datos simulados.

## Stack

| Pieza | Elección |
| --- | --- |
| UI | React 18 y TypeScript |
| Build | Vite 6 |
| Estilos | Tailwind CSS 4 |
| Rutas | React Router 6 |
| Gráficas e iconos | Recharts y lucide-react |
| Gestor de paquetes y runtime | Bun |

## Estructura

```
apps/web/
├── index.html
├── .env.example
├── public/
│   ├── godot/            # Lo que carga el visor: hoy un simulador, luego la exportación del juego
│   ├── assets/           # Assets de Figma y logos de RIWI
│   └── colaboradores/    # Logos de aliados
└── src/
    ├── App.tsx           # Rutas
    ├── pages/            # HomePage y AdminDashboard
    ├── components/       # GodotViewer, ConsentModal, RiwiAiAssistant, Navbar, carruseles y secciones
    ├── admin/            # Panel: sesión, layout protegido, página de inicio de sesión, textos y estilos
    ├── services/http.ts  # Solicitudes al backend y sus errores
    ├── services/api.ts   # Captura de UTM, eventos de analítica, métricas y el asistente
    ├── data/             # Contenido de la landing y métricas simuladas
    ├── hooks/            # Scroll y visibilidad de secciones
    └── types/            # Tipos compartidos de la analítica
```

## Rutas

| Ruta | Contenido |
| --- | --- |
| `/` | La landing pública: secciones de inicio, pilares, recorrido, espacios y aliados, el asistente y el visor 3D. Captura `utm_source`, `utm_medium` y `utm_campaign` de la URL. |
| `/admin` | El panel de métricas: KPIs, embudo por sala, tráfico por origen, tabla geográfica, filtro de 7 días, 30 días o histórico y exportación a CSV. Se carga bajo demanda para que la landing sea ligera en navegadores móviles. Requiere una sesión. |
| `/admin/login` | El inicio de sesión del panel, protegido con Turnstile. |
| Cualquier otra | Redirige a `/`. |

## Panel de administración

`admin/AdminApp.tsx` tiene las rutas del panel. `AdminLayout` las protege: no renderiza ninguna vista ni hace solicitudes de administración hasta que `GET /admin/auth/me` confirma la sesión.

- **Sesión.** El backend la guarda en una cookie `HttpOnly`, así que cada solicitud de administración usa `credentials: 'include'`. El backend debe responder con el origen exacto de la web y `Access-Control-Allow-Credentials: true`.
- **Sesión vencida.** Cualquier `401` de `adminRequest` vuelve al inicio de sesión con un mensaje. Al entrar, el administrador regresa a la página que estaba abriendo.
- **Inicio de sesión.** `POST /admin/auth/login` recibe `email`, `password` y `turnstile_token`, y responde con `email`, `role` (`admin` o `analyst`) y un `name` opcional. Cada token se envía una sola vez. El correo y la contraseña solo quedan en memoria.
- **Errores.** `429` desactiva el formulario hasta que termina `retry_after`. `captcha_failed`, `captcha_unavailable`, las credenciales incorrectas y los fallos de red tienen su propio mensaje. Un correo desconocido se ve igual que una contraseña incorrecta.
- **Roles.** `SECTIONS`, en `AdminLayout`, dice qué roles pueden abrir cada sección. La autoridad es el backend.
- **Preferencias.** El idioma y el tema del panel se guardan en `localStorage`, en `riwi_admin_locale` y `riwi_admin_theme`.

El panel necesita `VITE_API_URL` y `VITE_TURNSTILE_SITE_KEY`. Sin backend avisa que no está disponible. Mientras las métricas no vengan del backend (#17), el panel muestra datos de ejemplo con una etiqueta visible.

## El visor 3D

1. El visitante pulsa el botón del tour y se abre el **permiso de analítica**. La escena nunca carga sin aceptarlo.
2. Al aceptar, `GodotViewer` abre un diálogo a pantalla completa con un `<iframe>` que carga `/godot/index.html?utm_source=…&utm_medium=…&utm_campaign=…` y `allow="autoplay; fullscreen; gamepad"`.
3. La barra superior ofrece finalizar el recorrido, lo que abre el paso de conversión, o salir de él.

## Analítica y backend

`src/services/api.ts` es el único lugar que habla con el backend. Sin `VITE_API_URL`, la web sigue funcionando con datos locales:

| Función | Con `VITE_API_URL` | Sin ella |
| --- | --- | --- |
| `trackEvent` | Envía `POST /analytics/events` y además guarda los últimos 200 eventos en `sessionStorage` | Los guarda solo en `sessionStorage` |
| `fetchMetrics` | `GET /analytics/metrics?range=7d`, `30d` o `all` | Devuelve métricas simuladas tras una breve demora simulada |
| `askRiwiAssistant` | `POST /assistant/chat` con un timeout de 5 segundos | Responde con respuestas locales por palabra clave |

Cualquier fallo de red recurre al comportamiento local en silencio: el tracking nunca rompe la experiencia. `trackEvent` no guarda ni envía nada si la analítica no fue aceptada. Los tipos de evento son `tour_started`, `tour_completed`, `tour_exited`, `room_viewed`, `cta_coder_clicked` y `cta_business_clicked`.

### Permiso de analítica

`ConsentModal` pide solo el permiso de analítica. No cubre los datos personales del formulario de interés, que tienen su propia autorización (`docs/generals/consent-requirements.md`).

- `services/analyticsConsent.ts` guarda la decisión en `localStorage`, en la clave `riwi_analytics_consent`: `granted` o `denied`.
- La decisión llega al juego con `riwi:consent`. Ver [Puente con la página](../page-bridge.md).
- El visitante puede retirar el permiso con **Permiso de analítica**, en el pie de página. Si el juego está abierto, se cierra.
- Al rechazar se borran `riwi_visitor_uuid` y los eventos guardados en la pestaña. El progreso del recorrido se conserva.

## Protección contra bots con Turnstile

`TurnstileWidget` muestra un desafío de [Cloudflare Turnstile](https://developers.cloudflare.com/turnstile/) y devuelve un token. Lo usa el inicio de sesión del panel; ninguna página pública lo usa. El script de Cloudflare se descarga solo cuando el componente se renderiza, así que carga con `lazy` la página que lo use, como hace `/admin`.

El widget por sí solo no protege nada: el backend debe validar cada token con Cloudflare.

```tsx
const turnstile = useRef<TurnstileWidgetHandle>(null);

<TurnstileWidget
  ref={turnstile}
  action="admin_login"
  locale={locale}
  onVerify={setToken}
  onExpire={() => setToken(null)}
  onError={() => setToken(null)}
/>
```

Un token sirve una sola vez y durante 5 minutos. Después de cada envío fallido, bórralo y llama a `turnstile.current?.reset()` para obtener otro. Un token vencido se reemplaza solo y llega a `onVerify`.

### Crear el widget

1. En el panel de Cloudflare, abre **Turnstile** y agrega un widget en modo **Managed**.
2. Agrega los hostnames: `localhost`, el host de desarrollo y el de producción, sin protocolo ni puerto.
3. Guarda la **site key**, que es pública, como la variable de repositorio `TURNSTILE_SITE_KEY` en GitHub. El workflow Deploy la pasa al build como `VITE_TURNSTILE_SITE_KEY`. En tu equipo, define `VITE_TURNSTILE_SITE_KEY` en `apps/web/.env`.
4. Guarda la **clave secreta** solo en el backend, como `TURNSTILE_SECRET_KEY`. Nunca le pongas el prefijo `VITE_`: todo lo que lo lleva termina en el bundle.

### Claves de prueba

Cloudflare publica claves que funcionan en cualquier host, incluido `localhost`:

| Site key | Comportamiento |
| --- | --- |
| `1x00000000000000000000AA` | Siempre aprueba |
| `2x00000000000000000000AB` | Siempre bloquea |
| `3x00000000000000000000FF` | Fuerza un desafío interactivo |

Devuelven un token ficticio que solo aceptan las [claves secretas de prueba](https://developers.cloudflare.com/turnstile/troubleshooting/testing/), así que nunca las despliegues en producción. Con `bun run dev`, la página `/dev/turnstile` prueba cada clave, idioma y tema y lista los callbacks. Esa ruta no forma parte del build.

### Política de seguridad de contenido

La app no sirve una CSP hoy. Si se agrega, necesita:

```
script-src https://challenges.cloudflare.com;
frame-src https://challenges.cloudflare.com;
```

`connect-src 'self'` solo hace falta si se activa el modo pre-clearance.

### Solución de problemas

En desarrollo, el componente muestra el código de error debajo del mensaje.

| Código | Causa y solución |
| --- | --- |
| `missing_site_key` | `VITE_TURNSTILE_SITE_KEY` estaba vacía al compilar. Defínela y reinicia el servidor o vuelve a compilar. |
| `script_failed`, `load_timeout` | Un bloqueador de contenido, la red o la CSP bloquean `challenges.cloudflare.com`. Permítelo y reintenta. |
| `110100`, `110110`, `400020`, `400070` | La site key es incorrecta, no existe o está desactivada. |
| `110200` | El hostname no está en la lista del widget. Agrégalo en Cloudflare. |
| `110600`, `110620` | Se agotó el tiempo del desafío o de la interacción. Reintenta. |
| `200100` | El reloj del dispositivo está mal o la página es una copia antigua en caché. |
| `200500` | No se pudo cargar el marco del desafío. Revisa los bloqueadores y `frame-src`. |
| `300…`, `600…` | El desafío falló. Reintenta, o prueba con otro navegador u otra red. |
| `timeout-or-duplicate` (backend) | El token venció o ya se usó. Reinicia el widget antes de volver a enviar. |

## Configuración

| Variable | Descripción |
| --- | --- |
| `VITE_API_URL` | URL base del backend REST, sin barra final. Se lee al compilar y queda dentro del bundle, por lo que nunca debe contener secretos. |
| `VITE_TURNSTILE_SITE_KEY` | Site key pública del widget de Turnstile. Sin ella, `TurnstileWidget` muestra un error y nunca devuelve un token. |

## Scripts

```bash
bun install
bun run dev       # servidor de desarrollo de Vite en http://localhost:5173
bun run build     # tsc --noEmit y vite build en dist/
bun run preview   # sirve dist/ en http://localhost:4173
```

Todavía no hay linter ni pruebas automáticas; la verificación de tipos es parte del build.
