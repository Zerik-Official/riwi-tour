# Aplicación web

La cara pública de RIWI Tour: una landing en español e inglés, el asistente zorrito, el aviso de consentimiento, el visor a pantalla completa que aloja el tour 3D y el panel de administración. Las páginas públicas son 100% client-side y funcionan sin backend. El panel sí lo necesita.

## Stack

| Pieza | Elección |
| --- | --- |
| UI | React 18 y TypeScript |
| Build | Vite 6 |
| Estilos | Tailwind CSS 4 |
| Rutas | React Router 6 |
| Gráficas e iconos | Recharts y lucide-react |
| Modelo 3D de la sede | three.js |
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
    ├── pages/            # HomePage
    ├── components/       # GodotViewer, ConsentModal, RiwiAiAssistant, Navbar, carruseles y secciones
    ├── admin/            # Panel: sesión, layout protegido, páginas, textos y estilos
    ├── services/http.ts  # Solicitudes al backend y sus errores
    ├── services/api.ts   # Captura de UTM, eventos de analítica y el asistente
    ├── data/             # Contenido de la landing
    ├── hooks/            # Scroll y visibilidad de secciones
    └── types/            # Tipos compartidos de la analítica
```

## Rutas

| Ruta | Contenido |
| --- | --- |
| `/` | La landing pública: secciones de inicio, pilares, recorrido, espacios y aliados, el asistente y el visor 3D. Captura `utm_source`, `utm_medium` y `utm_campaign` de la URL. |
| `/admin` | Métricas de la experiencia 3D: visitas, duración, salas, computadores, formulario de interés y confiabilidad. Se carga bajo demanda para que la landing sea ligera en navegadores móviles. Requiere una sesión. |
| `/admin/assistant` | Métricas del asistente zorrito: preguntas, resultados, entradas de conocimiento, límites y costo. Requiere una sesión. |
| `/admin/screens` | Las pantallas de la sede: su contenido, su encendido y los archivos subidos. Solo para el rol `admin`. |
| `/admin/partners` | Las empresas del muro de aliados. Solo para el rol `admin`. |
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

El panel necesita `VITE_API_URL` y `VITE_TURNSTILE_SITE_KEY`. Sin backend avisa que no está disponible.

### Métricas

Los dos informes comparten `MetricsView`: rango de fechas, exportación y estados de carga, vacío y error. El panel nunca inventa cifras.

| Endpoint | Consulta | Origen |
| --- | --- | --- |
| `GET /admin/metrics/experience` | `from`, `to`, `device_class` | Contrato de #42 |
| `GET /admin/metrics/assistant` | `from`, `to` | Propuesto por la web para #17. El backend no lo ha confirmado |
| `GET /admin/metrics/{report}/export` | La misma del informe | Propuesto por la web. Responde con un archivo CSV |

- **Rango.** `from` y `to` son días de Bogotá y van en la URL de la página, así que un informe se puede compartir. La exportación envía la misma consulta que la vista.
- **Datos de ejemplo.** Cuando una respuesta trae `demo: true`, el informe muestra una etiqueta visible.
- **Grupos pequeños.** Cuando `suppressed` es `true`, los desgloses se ocultan para proteger a los visitantes.
- **Privacidad.** Los informes solo traen conteos. El texto de las preguntas nunca se pide.

Los tipos están en `admin/services/metricsApi.ts`.

### Pantallas

`/admin/screens` muestra los dispositivos de `GET /admin/displays` (#34) agrupados por sala, con su contenido y su encendido. Solo la puede abrir el rol `admin`.

- **Encendido.** Una pantalla tiene su propio interruptor y un estado efectivo, que calcula el backend: está apagada cuando su computador está apagado.
- **Cambios.** Un interruptor no se mueve hasta que el backend acepta el cambio. La confirmación muestra la nueva `revision` del catálogo.
- **Archivos.** `admin/files/inspectFile.ts` revisa el tipo real, el peso, las medidas en píxeles y la duración antes de subir. Imágenes: PNG, JPEG o WebP, hasta 2 MB y 2048 px. Videos: Ogg Theora, hasta 20 MB y 60 s.
- **Videos.** La mayoría de navegadores no reproduce Theora, así que el panel muestra el nombre del video en lugar de su imagen.

La web espera tres detalles que #34 todavía no define: cada cambio responde con el catálogo completo, `content` trae `media_id` y `name`, y un archivo inválido responde `422` con `invalid_type`, `too_large` o `invalid_dimensions`.

### Aliados

`/admin/partners` administra las empresas del muro de aliados con los endpoints de #51. Solo la puede abrir el rol `admin`.

- **Logo.** Los límites vienen de `limits` en `GET /admin/partners`. El navegador revisa el archivo con ellos y muestra una vista previa antes de guardar.
- **Orden.** Una tarjeta se mueve arrastrándola o con sus flechas. Ambas envían la lista completa de ids a `PUT /admin/partners/order`.
- **Errores.** Los códigos `422` `required`, `too_long`, `already_used` e `invalid_format` aparecen junto a su campo.

La web espera que cada cambio responda con el mismo cuerpo de `GET /admin/partners`, con la nueva `revision`.

## El visor 3D

1. El visitante pulsa el botón del tour y se abre el **permiso de analítica**. La escena nunca carga sin aceptarlo.
2. Al aceptar, `GodotViewer` abre un diálogo a pantalla completa con un `<iframe>` que carga `/godot/index.html?utm_source=…&utm_medium=…&utm_campaign=…` y `allow="autoplay; fullscreen; gamepad"`.
3. La barra superior ofrece finalizar el recorrido, lo que abre el paso de conversión, o salir de él.

## La sección de sedes

La sección `sedes` muestra las cuatro sedes en un mapa de Colombia. `data/campuses.ts` tiene su información, y solo la que RIWI ha confirmado: sin `address`, la sección dice que está pendiente.

El mapa sale de la cartografía oficial en `data/geo/colombia.json`. Después de cambiarla, ejecuta `node scripts/build-map.mjs` para escribir de nuevo `colombiaPaths.ts`.

## La maqueta de la sede

La sección `maqueta` muestra un modelo reducido de la sede de Barranquilla con three.js. `components/maquette/CampusMaquetteSection.tsx` lo carga solo cuando se acerca a la pantalla, y muestra un esqueleto hasta que está listo.

- **Modelos.** `public/assets/campus/` tiene el edificio y los muebles, exportados desde los scripts que construyen la sede de la experiencia 3D y comprimidos con meshopt.
- **Niveles y salas.** Un clic quita el techo. Un clic en una sala lleva la cámara adentro, y el desplazamiento recorre toda la sede según `journeyPlan.ts`.
- **Rutas de evacuación.** `evacuationPlan.ts` tiene las rutas, y la simulación muestra personas que las siguen. Es ilustrativa y no reemplaza el plan oficial.
- **Luz.** Sigue la hora de Barranquilla y se puede cambiar a mano.

## Analítica y backend

`src/services/api.ts` tiene las solicitudes de las páginas públicas. Sin `VITE_API_URL`, la web sigue funcionando con datos locales:

| Función | Con `VITE_API_URL` | Sin ella |
| --- | --- | --- |
| `trackEvent` | Envía `POST /analytics/events` y además guarda los últimos 200 eventos en `sessionStorage` | Los guarda solo en `sessionStorage` |
| `askRiwiAssistant` | `POST /assistant/chat` con un timeout de 5 segundos | Responde con respuestas locales por palabra clave |

Cualquier fallo de red recurre al comportamiento local en silencio: el tracking nunca rompe la experiencia. `trackEvent` no guarda ni envía nada si la analítica no fue aceptada. Los tipos de evento son `tour_started`, `tour_completed`, `tour_exited`, `room_viewed`, `cta_coder_clicked` y `cta_business_clicked`.

### Eventos del contrato

`src/services/webEvents.ts` envía los eventos del [contrato de analítica](../analytics-contract.md) con su sobre, solo después de que el visitante aceptó la analítica. `src/services/visitIdentity.ts` les da la identidad que anunció el juego. Sin el juego, usa `riwi_visitor_uuid`, o lo crea, y un `session_id` que vive en memoria. Los eventos de `trackEvent` siguen usando su propio formato.

### Permiso de analítica

`ConsentModal` pide solo el permiso de analítica. No cubre los datos personales del formulario de interés, que tienen su propia autorización (`docs/generals/consent-requirements.md`).

- `services/analyticsConsent.ts` guarda la decisión en `localStorage`, en la clave `riwi_analytics_consent`: `granted` o `denied`.
- La decisión llega al juego con `riwi:consent`. Ver [Puente con la página](../page-bridge.md).
- El visitante puede retirar el permiso con **Permiso de analítica**, en el pie de página. Si el juego está abierto, se cierra.
- Al rechazar se borran `riwi_visitor_uuid` y los eventos guardados en la pestaña. El progreso del recorrido se conserva.

## Formulario de interés

**Quiero ser Coder** abre `components/interest/InterestFormDialog.tsx`, que envía `POST /registrations` (#16). El formulario necesita `VITE_API_URL` y `VITE_TERMS_VERSION`; sin ellas, el botón lleva al sitio oficial.

- **Aviso.** `privacyNotice.ts` tiene el texto aprobado en [consent-requirements.md](../../generals/consent-requirements.md), al lado del formulario. `VITE_TERMS_VERSION` es la versión que se envía como `terms_version`. Debe corresponder a ese texto y ser una versión que el backend conozca. `2026-01` es provisional, solo para pruebas locales.
- **Validación.** `interestForm.ts` revisa el formato y la edad mínima de 18 años. El backend tiene la última palabra: cada código `422` tiene su mensaje junto al campo. Cuando rechaza la versión, el formulario conserva los datos y pide recargar la página.
- **Privacidad.** Los datos viven solo en memoria. `visitor_uuid` se envía solo si se aceptó la analítica. Los eventos llevan la sede o los códigos de error, nunca datos personales.
- **Reintentos.** Los fallos de red, `429` y `503` conservan los datos. Una persona que ya estaba registrada ve el mismo mensaje que una nueva.

Los tipos están escritos a mano en `registrationApi.ts`, porque el backend todavía no publica `/registrations` en su documento OpenAPI.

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
| `VITE_TERMS_VERSION` | Versión publicada del aviso de privacidad del formulario de interés. Sin ella, el formulario no se ofrece. |

## Scripts

```bash
bun install
bun run dev       # servidor de desarrollo de Vite en http://localhost:5173
bun run build     # tsc --noEmit y vite build en dist/
bun run preview   # sirve dist/ en http://localhost:4173
```

Todavía no hay linter ni pruebas automáticas; la verificación de tipos es parte del build.
