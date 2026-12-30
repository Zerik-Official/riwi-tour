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
    ├── services/api.ts   # Captura de UTM, eventos de analítica, métricas y el asistente
    ├── data/             # Contenido de la landing y métricas simuladas
    ├── hooks/            # Scroll y visibilidad de secciones
    └── types/            # Tipos compartidos de la analítica
```

## Rutas

| Ruta | Contenido |
| --- | --- |
| `/` | La landing pública: secciones de inicio, pilares, recorrido, espacios y aliados, el asistente y el visor 3D. Captura `utm_source`, `utm_medium` y `utm_campaign` de la URL. |
| `/admin` | El panel de métricas: KPIs, embudo por sala, tráfico por origen, tabla geográfica, filtro de 7 días, 30 días o histórico y exportación a CSV. Se carga bajo demanda para que la landing sea ligera en navegadores móviles. |
| Cualquier otra | Redirige a `/`. |

El panel todavía no tiene autenticación. Las reglas de negocio exigen autorización antes de mostrar datos reales, así que debe existir antes de conectarlo a un backend real.

## El visor 3D

1. La página abre con la experiencia ocupando la ventana, y el juego empieza a cargar enseguida en un `<iframe>` con `/godot/index.html?utm_source=…&utm_medium=…&utm_campaign=…`. Encima se muestra el **permiso de analítica**, salvo que el visitante ya lo haya aceptado.
2. Al aceptar, el visitante entra al recorrido. Si cancela, ve la página y el juego queda cargado pero oculto.
3. **Ver sitio** o `Esc` muestran la página, con el juego en su marco. **Volver a la experiencia** regresa al mismo punto. El `<iframe>` nunca se vuelve a montar entre las dos vistas.
4. La barra superior también ofrece finalizar el recorrido, lo que abre el paso de conversión.

La experiencia solo abre así en la primera visita de cada pestaña (`services/visitState.ts`). Al recargar se muestra la página. Si el visitante estaba dentro de la experiencia, `ResumeDialog` le ofrece reanudarla; después el juego pregunta si continúa desde la posición guardada o empieza de nuevo. Los navegadores solo permiten la pantalla completa real después de un clic, así que quien ya aceptó ve la experiencia ocupando la ventana.

Si el visitante elige otra calidad gráfica antes de entrar, el juego se carga de nuevo con ella.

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

`TurnstileWidget` muestra un desafío de [Cloudflare Turnstile](https://developers.cloudflare.com/turnstile/) y devuelve un token. Está listo para el inicio de sesión de administración; ninguna página pública lo usa todavía. El script de Cloudflare se descarga solo cuando el componente se renderiza, así que carga con `lazy` la página que lo use, como hace `/admin`.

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
