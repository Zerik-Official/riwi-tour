# Servicios

RIWI Tour se compone de tres componentes que se construyen y prueban por separado. El juego y la web viven en este repositorio; el backend está previsto y es de otra persona.

| Componente | Stack | Responsabilidad | Carpeta | Puerto (local) |
| --- | --- | --- | --- | --- |
| [Juego](godot.md) | Godot 4.8, GDScript tipado, exportación Web | Tour 3D en primera persona, identidad del visitante, guardado y reanudación del progreso | `apps/godot` | Ninguno; se ejecuta desde el editor |
| [Aplicación web](web.md) | React 18, TypeScript, Vite 6, Tailwind CSS 4, Bun | Landing, asistente, consentimiento, panel y el visor que incrusta el juego | `apps/web` | `5173` (dev), `4173` (preview) |
| [Backend](backend.md) | FastAPI, SQLAlchemy, WebSockets (previsto) | Guarda el progreso y la analítica | `apps/backend` | Sin definir |

## Convenciones compartidas

- **Inglés en el código, español para el visitante.** Identificadores, comentarios de documentación y logs van en inglés. Todo texto que lee el visitante está en español, o en español e inglés en la landing.
- **Comentarios de documentación, no narración.** GDScript usa bloques `##`, TypeScript usa bloques JSDoc. Los comentarios ordinarios se reservan para detalles no evidentes.
- **Configuración desde el entorno.** Cada app lee ajustes opcionales de su propio archivo `.env`, con un `.env.example` al lado; ver [Primeros pasos](../getting-started.md#configuracion-del-entorno). Un ajuste ausente nunca es un error: la app recurre a un comportamiento local.
- **Los fallos no llegan al visitante.** Un backend que no responde no debe romper la experiencia: la web recurre a datos simulados y el juego al almacenamiento local.
- **Conventional Commits y pull requests a `dev`.** Los commits son pequeños, lógicos y se describen como `type(scope): description`. Los pull requests apuntan a `dev`; `main` recibe los releases.
