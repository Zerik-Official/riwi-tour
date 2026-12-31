# RIWI Tour

RIWI Tour es una experiencia web inmersiva de la sede RIWI Barranquilla. Las personas descubren qué es RIWI en una landing, resuelven sus preguntas con el asistente zorrito y recorren la sede en un tour 3D en primera persona que corre en el navegador, en escritorio y en móvil.

Se compone de una app web y un juego en Godot. La app web (React y TypeScript) es la landing, el panel de administración y el contenedor que incrusta el juego en un `<iframe>`. El juego (Godot 4.8, GDScript tipado, exportado a Web) es el tour 3D: identifica a cada visitante con un UUID anónimo, guarda dónde se quedó y le ofrece continuar desde ahí en la siguiente visita. Un backend (FastAPI, SQLAlchemy) guardará ese progreso y la analítica; mientras no exista, todo recurre al almacenamiento del navegador.

## Por dónde empezar

| Si quieres | Lee |
| --- | --- |
| Ejecutar la web o abrir el juego en tu máquina | [Primeros pasos](getting-started.md) |
| Entender cómo encajan las piezas | [Arquitectura](architecture.md) |
| Saber cómo se guarda y sincroniza la identidad y el progreso del visitante | [Sincronización del progreso](progress-sync.md) |
| Trabajar en el juego, la web o el backend | [Servicios](services/index.md): [juego](services/godot.md), [web](services/web.md), [backend](services/backend.md) |
| Leer los workflows de CI o verificar un cambio a mano | [Pruebas y CI](testing.md) |
| Compilar el juego para Web o publicar el sitio | [Despliegue](deployment.md) |
| Consultar un término | [Glosario](glossary.md) |

## Contenido

**Arquitectura**

- [Visión general](architecture.md): componentes, comunicación entre la web, el juego y el backend, y el flujo de arranque de la experiencia.
- [Sincronización del progreso](progress-sync.md): la identidad anónima, el progreso guardado, los mensajes WebSocket, la reanudación y la reconexión.

**Servicios**

- [Servicios](services/index.md): los tres componentes y sus convenciones compartidas.
- [Juego (Godot)](services/godot.md), [Aplicación web](services/web.md) y [Backend](services/backend.md): stack, estructura, configuración y estado de cada uno.

**Operación**

- [Pruebas y CI](testing.md): los workflows de GitHub Actions, las comprobaciones locales y la verificación manual de la experiencia.
- [Despliegue](deployment.md): exportar el juego, inyectar la URL del backend y publicar la web.

**Referencia**

- [Glosario](glossary.md): términos del producto y de ingeniería.

La definición del producto (alcance, recorrido del visitante y reglas de negocio) y la base de conocimiento aprobada del asistente están en `docs/generals/product-scope.md` y `docs/generals/riwi-knowledge-base.md`.
