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

1. El visitante pulsa el botón del tour y se abre el **aviso de consentimiento** (Ley 1581 de 2012 de Colombia). La escena nunca carga sin aceptación.
2. Al aceptar, `GodotViewer` abre un diálogo a pantalla completa con un `<iframe>` que carga `/godot/index.html?utm_source=…&utm_medium=…&utm_campaign=…` y `allow="autoplay; fullscreen; gamepad"`.
3. La barra superior ofrece finalizar el recorrido, lo que abre el paso de conversión, o salir de él.

## Analítica y backend

`src/services/api.ts` es el único lugar que habla con el backend. Sin `VITE_API_URL`, la web sigue funcionando con datos locales:

| Función | Con `VITE_API_URL` | Sin ella |
| --- | --- | --- |
| `trackEvent` | Envía `POST /analytics/events` y además guarda los últimos 200 eventos en `sessionStorage` | Los guarda solo en `sessionStorage` |
| `fetchMetrics` | `GET /analytics/metrics?range=7d`, `30d` o `all` | Devuelve métricas simuladas tras una breve demora simulada |
| `askRiwiAssistant` | `POST /assistant/chat` con un timeout de 30 segundos | Muestra el mensaje seguro de "no disponible", o respuestas locales de demo con `VITE_ASSISTANT_DEMO=true` |

Un fallo del tracking o de las métricas es silencioso y nunca rompe la experiencia. Un fallo del asistente muestra un mensaje seguro con un botón para reintentar. Los tipos de evento son `tour_started`, `tour_completed`, `tour_exited`, `consent_accepted`, `room_viewed`, `cta_coder_clicked` y `cta_business_clicked`.

## Configuración

| Variable | Descripción |
| --- | --- |
| `VITE_API_URL` | URL base del backend REST, sin barra final. Se lee al compilar y queda dentro del bundle, por lo que nunca debe contener secretos. |
| `VITE_ASSISTANT_DEMO` | `true` activa las respuestas locales por palabra clave del asistente cuando no hay `VITE_API_URL`. No están validadas, así que es solo para demos. El despliegue de `dev` lo activa; producción nunca. |

## Scripts

```bash
bun install
bun run dev       # servidor de desarrollo de Vite en http://localhost:5173
bun run build     # tsc --noEmit y vite build en dist/
bun run preview   # sirve dist/ en http://localhost:4173
```

Todavía no hay linter ni pruebas automáticas; la verificación de tipos es parte del build.
