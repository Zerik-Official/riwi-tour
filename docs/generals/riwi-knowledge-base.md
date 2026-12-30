# Base de conocimiento del asistente de RIWI Tour

> Estado del documento: contenido aprobado por RIWI el 2026-12-23. KB-007, KB-008 y KB-009 siguen en `draft` hasta que el producto coincida con ellas.

Esta base contiene información que el zorrito puede utilizar para orientar a los visitantes de la experiencia web inmersiva RIWI Tour. Cada entrada debe conservar su fuente, estado y fecha de revisión antes de publicarse. El equipo decide qué información es válida y publicable; no se requiere aprobación externa.

## Estados

- `draft`: propuesta pendiente de revisión.
- `approved`: validada por una persona del equipo (`reviewed_by`) y autorizada para producción.
- `retired`: retirada porque está desactualizada o ya no aplica.

## Reglas de uso

- El asistente solo debe responder con entradas `approved`.
- Si no existe una entrada aprobada, debe reconocer que no tiene información confirmada y ofrecer un canal oficial.
- Las fechas, requisitos, convocatorias, becas, costos y decisiones de admisión deben validarse antes de publicarse.
- El asistente no debe afirmar que una persona fue aceptada o que tiene un cupo asignado.
- La información de la convocatoria debe mantenerse separada de la información general de la experiencia.
- Cada entrada tiene un id estable (`KB-nnn`) y debe existir en español e inglés antes de aprobarse.
- La información que cambia con el tiempo (fechas, convocatorias, becas, precios, requisitos) debe incluir una fecha de vigencia (`valid_until`).
- La fuente (`source`) indica de dónde proviene la información para que cualquier miembro del equipo pueda verificarla.
- El comportamiento del asistente se define en #2, #6 y #7.

## Formato de las entradas

Cada entrada usa los campos de la historia [#3](https://github.com/Zerik-Official/riwi-tour/issues/3). `version` empieza en 1 y aumenta cada vez que cambia el contenido aprobado. Un campo con `—` está vacío. "Revisión requerida" es una nota para el equipo y no llega al asistente.

Para aprobar una entrada, una persona del equipo completa `reviewed_at` y `reviewed_by` y cambia `status` a `approved`.

## Carga y validación

El backend lee este archivo al iniciar y solo entrega al asistente las entradas aprobadas y vigentes. Para ver un cambio hay que reiniciar el servicio. Si el archivo falta o una entrada está mal escrita, el servicio no inicia.

Para validarlo, desde `apps/backend` y con el entorno virtual activo:

```bash
python -m app.assistant.knowledge_file
```

El CI ejecuta el mismo comando y falla si una entrada `approved`:

- no tiene pregunta, respuesta en ambos idiomas, fuente, responsable o fecha de revisión;
- usa un tema o un enlace que no está en el `manifest.json` del prompt;
- está vencida según `valid_until`;
- supera las 80 palabras en alguna respuesta.

También falla si una entrada, sin importar su estado, tiene un campo inválido o un id repetido.

## Entradas iniciales

### KB-001 — Identidad de RIWI

| Campo | Valor |
| --- | --- |
| `id` | `KB-001` |
| `version` | 1 |
| `topic` | `riwi_identity` |
| `question` | ¿Qué es RIWI? |
| `approved_answer_es` | RIWI es un Centro de Entrenamiento en Desarrollo de Software que forma personas para convertirse en developers y prepararse para el mundo laboral en el sector tecnológico. Su lema es "Be a coder, change your world". |
| `approved_answer_en` | RIWI is a Software Development Training Center that prepares people to become developers and enter the job market in the technology sector. Its motto is "Be a coder, change your world". |
| `source` | Notas de contenido de RIWI, aprobadas por Maria Alejandra |
| `status` | `approved` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | 2026-12-23 |
| `reviewed_by` | Maria Alejandra |
| `links` | https://riwi.io/ |

### KB-002 — Sede Barranquilla

| Campo | Valor |
| --- | --- |
| `id` | `KB-002` |
| `version` | 1 |
| `topic` | `barranquilla_campus` |
| `question` | ¿Dónde queda la sede y qué sede muestra la experiencia? |
| `approved_answer_es` | RIWI Tour muestra RIWI Sede Barranquilla, ubicada en la Calle 40 #46-223, en Barrio Abajo, al lado de la Fábrica de Cultura. |
| `approved_answer_en` | RIWI Tour shows the RIWI Barranquilla campus, located at Calle 40 #46-223, in the Barrio Abajo neighborhood, next to the Fábrica de Cultura. |
| `source` | Notas de contenido de RIWI, aprobadas por Maria Alejandra |
| `status` | `approved` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | 2026-12-23 |
| `reviewed_by` | Maria Alejandra |
| `links` | — |

### KB-003 — Pilares de formación

| Campo | Valor |
| --- | --- |
| `id` | `KB-003` |
| `version` | 1 |
| `topic` | `training_pillars` |
| `question` | ¿Qué se aprende en RIWI? |
| `approved_answer_es` | La formación de RIWI tiene tres pilares: desarrollo de software e inteligencia artificial, inglés y habilidades para la vida. |
| `approved_answer_en` | RIWI's training has three pillars: software development and artificial intelligence, English and life skills. |
| `source` | `apps/web/src/data/riwiContent.ts`: `PILLARS`. Notas de contenido de RIWI, aprobadas por Maria Alejandra |
| `status` | `approved` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | 2026-12-23 |
| `reviewed_by` | Maria Alejandra |
| `links` | — |

### KB-004 — Desarrollo de software e IA

| Campo | Valor |
| --- | --- |
| `id` | `KB-004` |
| `version` | 1 |
| `topic` | `software_development_and_ai` |
| `question` | ¿Cómo se aprende desarrollo de software e inteligencia artificial? |
| `approved_answer_es` | Se aprende de forma práctica: los coders programan, trabajan en retos reales y usan inteligencia artificial como parte de su formación. |
| `approved_answer_en` | Learning is hands-on: coders write code, work on real challenges and use artificial intelligence as part of their training. |
| `source` | `apps/web/src/data/riwiContent.ts`: `PILLARS` (`code`), `ROOMS` (`aula-desarrollo`) |
| `status` | `approved` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | 2026-12-23 |
| `reviewed_by` | Maria Alejandra |
| `links` | — |

### KB-005 — Inglés

| Campo | Valor |
| --- | --- |
| `id` | `KB-005` |
| `version` | 1 |
| `topic` | `english` |
| `question` | ¿Por qué se incluye inglés en la formación? |
| `approved_answer_es` | El inglés forma parte de la rutina de aprendizaje y ayuda a los coders a conectar con oportunidades del mercado global. |
| `approved_answer_en` | English is part of the learning routine and helps coders connect with opportunities in the global market. |
| `source` | `apps/web/src/data/riwiContent.ts`: `PILLARS` (`globe`), `ROOMS` (`aula-ingles`). Notas de contenido de RIWI, aprobadas por Maria Alejandra |
| `status` | `approved` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | 2026-12-23 |
| `reviewed_by` | Maria Alejandra |
| `links` | — |

### KB-006 — Habilidades para la vida

| Campo | Valor |
| --- | --- |
| `id` | `KB-006` |
| `version` | 1 |
| `topic` | `life_skills` |
| `question` | ¿Qué son las habilidades para la vida? |
| `approved_answer_es` | Son el pilar de RIWI dedicado a la formación socioemocional y al trabajo en equipo. |
| `approved_answer_en` | They are the RIWI pillar focused on socio-emotional learning and teamwork. |
| `source` | `apps/web/src/data/riwiContent.ts`: `PILLARS` (`users`), `ROOMS` (`socioemocional`). Notas de contenido de RIWI, aprobadas por Maria Alejandra |
| `status` | `approved` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | 2026-12-23 |
| `reviewed_by` | Maria Alejandra |
| `links` | — |

### KB-007 — Espacios del recorrido

| Campo | Valor |
| --- | --- |
| `id` | `KB-007` |
| `version` | 1 |
| `topic` | `authorized_spaces` |
| `question` | ¿Qué espacios puedo conocer en el recorrido? |
| `approved_answer_es` | El recorrido presenta seis espacios: fachada y recepción, aula de desarrollo, aula de inglés, espacio socioemocional, zona de proyectos, y cierre y empleabilidad. |
| `approved_answer_en` | The tour presents six spaces: facade and reception, development classroom, English classroom, socio-emotional space, projects zone, and closing and employability. |
| `source` | `apps/web/src/data/riwiContent.ts`: `ROOMS`. Notas de contenido de RIWI, aprobadas por Maria Alejandra |
| `status` | `draft` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | — |
| `reviewed_by` | — |
| `links` | — |

**Revisión requerida:** **No aprobar todavía.** RIWI confirmó estos seis espacios y pidió no mostrar administración. Falta que el producto coincida: las tarjetas de la landing presentan otros cinco, incluida administración, y el juego solo tiene una sala de la sede, sin acceso desde la calle (`docs/es/services/godot.md`).

### KB-008 — Zona de proyectos

| Campo | Valor |
| --- | --- |
| `id` | `KB-008` |
| `version` | 1 |
| `topic` | `authorized_spaces` |
| `question` | ¿Qué se muestra en la zona de proyectos? |
| `approved_answer_es` | La zona de proyectos es un espacio para presentar soluciones creadas por los coders. |
| `approved_answer_en` | The projects zone is a space that presents solutions built by coders. |
| `source` | `apps/web/src/data/riwiContent.ts`: `ROOMS` (`zona-proyectos`) |
| `status` | `draft` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | — |
| `reviewed_by` | — |
| `links` | — |

**Revisión requerida:** **No aprobar todavía.** Depende de KB-007. RIWI confirmó el espacio. Falta definir los proyectos que aparecen y sus autorizaciones.

### KB-009 — Empleabilidad y aliados

| Campo | Valor |
| --- | --- |
| `id` | `KB-009` |
| `version` | 1 |
| `topic` | `tour_3d` |
| `question` | ¿Qué ocurre al final del recorrido? |
| `approved_answer_es` | Al final del recorrido se presentan los próximos pasos y la conexión de RIWI con empresas aliadas. |
| `approved_answer_en` | The end of the tour presents the next steps and RIWI's connection with partner companies. |
| `source` | `apps/web/src/data/riwiContent.ts`: `ROOMS` (`cierre`), `UI` (`ctaCoder`, `ctaBusiness`) |
| `status` | `draft` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | — |
| `reviewed_by` | — |
| `links` | https://riwi.io/ |

**Revisión requerida:** **No aprobar todavía.** Depende de KB-007. RIWI confirmó el espacio de cierre y empleabilidad. Falta confirmar los aliados y sus enlaces.

### KB-010 — Inscripción e interés

| Campo | Valor |
| --- | --- |
| `id` | `KB-010` |
| `version` | 1 |
| `topic` | `interest_form` |
| `question` | ¿Cómo puedo postularme? |
| `approved_answer_es` | El proceso oficial de inscripción se realiza por los canales oficiales de RIWI. En RIWI Tour puedes manifestar tu interés, pero enviar el formulario no garantiza admisión ni cupo. |
| `approved_answer_en` | The official application process takes place through RIWI's official channels. In RIWI Tour you can express your interest, but submitting the form does not guarantee admission or a spot. |
| `source` | `docs/generals/product-scope.md`: reglas de negocio; `apps/web/src/data/riwiContent.ts`: `OFFICIAL.riwiUrl` |
| `status` | `approved` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | 2026-12-23 |
| `reviewed_by` | Maria Alejandra |
| `links` | https://riwi.io/ |

**Nota:** Revisar la respuesta cuando se defina la URL oficial de inscripción (RIWI Join o riwi.io).

### KB-011 — Becas y convocatorias

| Campo | Valor |
| --- | --- |
| `id` | `KB-011` |
| `version` | 1 |
| `topic` | `official_channels` |
| `question` | ¿Cómo funcionan las becas y cuál es la convocatoria vigente? |
| `approved_answer_es` | Las condiciones de las becas y las fechas de cada convocatoria se publican en los canales oficiales de RIWI. Consúltalas allí para tener la información vigente. |
| `approved_answer_en` | Scholarship conditions and the dates of each call are published on RIWI's official channels. Please check them there for up-to-date information. |
| `source` | Términos oficiales de la convocatoria, pendientes de aprobación |
| `status` | `retired` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | — |
| `reviewed_by` | — |
| `links` | https://riwi.io/ |

**Revisión requerida:** Retirada antes de publicarse. RIWI pidió que el asistente no mencione convocatorias, y la información de becas la valida Jenny. Mientras tanto, estas preguntas reciben el mensaje de información no confirmada, con el canal oficial.

### KB-012 — Modalidad

| Campo | Valor |
| --- | --- |
| `id` | `KB-012` |
| `version` | 1 |
| `topic` | `training_pillars` |
| `question` | ¿La formación es presencial o virtual? |
| `approved_answer_es` | La formación de RIWI es 100% presencial, de lunes a viernes. |
| `approved_answer_en` | RIWI's training is 100% in person, Monday to Friday. |
| `source` | Notas de contenido de RIWI, aprobadas por Maria Alejandra |
| `status` | `approved` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | 2026-12-23 |
| `reviewed_by` | Maria Alejandra |
| `links` | — |

### KB-013 — Duración

| Campo | Valor |
| --- | --- |
| `id` | `KB-013` |
| `version` | 1 |
| `topic` | `training_pillars` |
| `question` | ¿Cuánto dura la formación? |
| `approved_answer_es` | La formación dura 10 meses, y hay 2 meses para la vinculación laboral. |
| `approved_answer_en` | The training lasts 10 months, and there are 2 months for job placement. |
| `source` | Notas de contenido de RIWI, aprobadas por Maria Alejandra |
| `status` | `approved` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | 2026-12-23 |
| `reviewed_by` | Maria Alejandra |
| `links` | — |

**Nota:** No dar a entender que la vinculación laboral está garantizada.

### KB-014 — Metodología

| Campo | Valor |
| --- | --- |
| `id` | `KB-014` |
| `version` | 1 |
| `topic` | `training_pillars` |
| `question` | ¿Cómo es la metodología? |
| `approved_answer_es` | El 30% del aprendizaje lo guía el team leader y el 70% es trabajo del coder. |
| `approved_answer_en` | 30% of the learning is guided by the team leader and 70% is work done by the coder. |
| `source` | Notas de contenido de RIWI, aprobadas por Maria Alejandra |
| `status` | `approved` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | 2026-12-23 |
| `reviewed_by` | Maria Alejandra |
| `links` | — |

### KB-015 — Tecnologías

| Campo | Valor |
| --- | --- |
| `id` | `KB-015` |
| `version` | 1 |
| `topic` | `software_development_and_ai` |
| `question` | ¿Qué tecnologías se aprenden? |
| `approved_answer_es` | Según el módulo, se trabaja con Python, HTML, JavaScript y bases de datos. Después hay rutas avanzadas con otras tecnologías. |
| `approved_answer_en` | Depending on the module, coders work with Python, HTML, JavaScript and databases. After that, there are advanced routes with other technologies. |
| `source` | Notas de contenido de RIWI, aprobadas por Maria Alejandra |
| `status` | `approved` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | 2026-12-23 |
| `reviewed_by` | Maria Alejandra |
| `links` | — |

## Registro de validación

| Campo | Valor |
| --- | --- |
| Responsable de validación | Maria Alejandra o Danitza. Becas y convocatorias: Jenny |
| Contenido aprobado | Notas de contenido de RIWI. Aprobación de Maria Alejandra, comunicada por Aleja el 2026-12-23 |
| Validación de la redacción de cada entrada | Aprobada, comunicada por Aleja el 2026-12-23 |
| Versión de la política de datos | Por definir |
| Versión de los términos de convocatoria | Por definir |
| URL oficial de inscripción | Por definir |
| Espacios aprobados para la sede | Todos, excepto administración (Danitza) |

## Checklist para publicar una entrada

- [ ] La fuente fue revisada.
- [ ] El contenido fue aprobado por el equipo.
- [ ] La respuesta no contiene información temporal sin fecha de vigencia.
- [ ] Los enlaces fueron comprobados.
- [ ] La entrada tiene responsable y fecha de revisión.
- [ ] El estado cambió a `approved`.
- [ ] El comando de validación termina sin errores.
