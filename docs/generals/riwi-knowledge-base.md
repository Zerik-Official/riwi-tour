# Base de conocimiento del asistente de RIWI Tour

> Estado del documento: borrador pendiente de validación por el equipo de desarrollo.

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
- La carga de las entradas en el asistente se define en la historia #3; el comportamiento del asistente, en #2, #6 y #7.

## Formato de las entradas

Cada entrada usa los campos de la historia [#3](https://github.com/Zerik-Official/riwi-tour/issues/3). `version` empieza en 1 y aumenta cada vez que cambia el contenido aprobado. Un campo con `—` está vacío. "Revisión requerida" es una nota para el equipo y no llega al asistente.

Para aprobar una entrada, una persona del equipo completa `reviewed_at` y `reviewed_by` y cambia `status` a `approved`.

## Entradas iniciales

### KB-001 — Identidad de RIWI

| Campo | Valor |
| --- | --- |
| `id` | `KB-001` |
| `version` | 1 |
| `topic` | `riwi_identity` |
| `question` | ¿Qué es RIWI? |
| `approved_answer_es` | RIWI forma talento Tech con una formación práctica en desarrollo de software e inteligencia artificial, inglés y habilidades para la vida. |
| `approved_answer_en` | RIWI trains Tech talent through hands-on learning in software development and artificial intelligence, English and life skills. |
| `source` | `apps/web/src/data/riwiContent.ts`: `OFFICIAL.tagline`, `PILLARS` |
| `status` | `draft` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | — |
| `reviewed_by` | — |
| `links` | https://riwi.io/ |

**Revisión requerida:** Confirmar el texto institucional.

### KB-002 — Sede Barranquilla

| Campo | Valor |
| --- | --- |
| `id` | `KB-002` |
| `version` | 1 |
| `topic` | `barranquilla_campus` |
| `question` | ¿Dónde queda la sede y qué sede muestra la experiencia? |
| `approved_answer_es` | RIWI Tour muestra la sede RIWI Barranquilla, ubicada en la Calle 40 #46-223, Barranquilla, Colombia. |
| `approved_answer_en` | RIWI Tour shows the RIWI Barranquilla campus, located at Calle 40 #46-223, Barranquilla, Colombia. |
| `source` | `apps/web/src/data/riwiContent.ts`: `OFFICIAL.approaText`, `OFFICIAL.addressFooter` |
| `status` | `draft` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | — |
| `reviewed_by` | — |
| `links` | — |

**Revisión requerida:** Confirmar la dirección, que se añadió a la respuesta desde la fuente, y la autorización de uso.

### KB-003 — Pilares de formación

| Campo | Valor |
| --- | --- |
| `id` | `KB-003` |
| `version` | 1 |
| `topic` | `training_pillars` |
| `question` | ¿Qué se aprende en RIWI? |
| `approved_answer_es` | La formación de RIWI tiene tres pilares: desarrollo de software e inteligencia artificial, inglés y habilidades para la vida. |
| `approved_answer_en` | RIWI's training has three pillars: software development and artificial intelligence, English and life skills. |
| `source` | `apps/web/src/data/riwiContent.ts`: `PILLARS` |
| `status` | `draft` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | — |
| `reviewed_by` | — |
| `links` | — |

**Revisión requerida:** Confirmar los nombres y el alcance de cada pilar.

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
| `status` | `draft` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | — |
| `reviewed_by` | — |
| `links` | — |

**Revisión requerida:** Confirmar que el mensaje refleje el programa vigente.

### KB-005 — Inglés

| Campo | Valor |
| --- | --- |
| `id` | `KB-005` |
| `version` | 1 |
| `topic` | `english` |
| `question` | ¿Por qué se incluye inglés en la formación? |
| `approved_answer_es` | El inglés forma parte de la rutina de aprendizaje y ayuda a los coders a conectar con oportunidades del mercado global. |
| `approved_answer_en` | English is part of the learning routine and helps coders connect with opportunities in the global market. |
| `source` | `apps/web/src/data/riwiContent.ts`: `PILLARS` (`globe`), `ROOMS` (`aula-ingles`) |
| `status` | `draft` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | — |
| `reviewed_by` | — |
| `links` | — |

**Revisión requerida:** Confirmar la metodología. La respuesta no menciona intensidad ni nivel requerido porque la fuente no los respalda.

### KB-006 — Habilidades para la vida

| Campo | Valor |
| --- | --- |
| `id` | `KB-006` |
| `version` | 1 |
| `topic` | `life_skills` |
| `question` | ¿Qué son las habilidades para la vida? |
| `approved_answer_es` | Son el pilar de RIWI dedicado a la formación socioemocional y al trabajo en equipo. |
| `approved_answer_en` | They are the RIWI pillar focused on socio-emotional learning and teamwork. |
| `source` | `apps/web/src/data/riwiContent.ts`: `PILLARS` (`users`), `ROOMS` (`socioemocional`) |
| `status` | `draft` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | — |
| `reviewed_by` | — |
| `links` | — |

**Revisión requerida:** Confirmar la descripción institucional.

### KB-007 — Espacios del recorrido

| Campo | Valor |
| --- | --- |
| `id` | `KB-007` |
| `version` | 1 |
| `topic` | `authorized_spaces` |
| `question` | ¿Qué espacios puedo conocer en el recorrido? |
| `approved_answer_es` | El recorrido presenta seis espacios: fachada y recepción, aula de desarrollo, aula de inglés, espacio socioemocional, zona de proyectos, y cierre y empleabilidad. |
| `approved_answer_en` | The tour presents six spaces: facade and reception, development classroom, English classroom, socio-emotional space, projects zone, and closing and employability. |
| `source` | `apps/web/src/data/riwiContent.ts`: `ROOMS` |
| `status` | `draft` |
| `valid_from` | — |
| `valid_until` | — |
| `reviewed_at` | — |
| `reviewed_by` | — |
| `links` | — |

**Revisión requerida:** **No aprobar todavía.** La landing anuncia seis espacios, pero el juego actual muestra las calles y la Fábrica de Cultura, y solo tiene una sala de la sede, sin acceso desde la calle (`docs/es/services/godot.md`). Definir los espacios aprobados.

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

**Revisión requerida:** **No aprobar todavía.** Depende de KB-007. Confirmar además los proyectos, las imágenes y sus autorizaciones.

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

**Revisión requerida:** **No aprobar todavía.** Depende de KB-007. Confirmar además los aliados y sus enlaces.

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
| `status` | `draft` |
| `valid_from` | — |
| `valid_until` | Por definir |
| `reviewed_at` | — |
| `reviewed_by` | — |
| `links` | https://riwi.io/ |

**Revisión requerida:** Confirmar que el formulario de interés esté publicado y la URL oficial de inscripción (RIWI Join o riwi.io).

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
| `status` | `draft` |
| `valid_from` | — |
| `valid_until` | Por definir |
| `reviewed_at` | — |
| `reviewed_by` | — |
| `links` | https://riwi.io/ |

**Revisión requerida:** Confirmar que los canales oficiales publican esta información. La landing dice «Becas 100% condonables»; esa cifra no se incluye hasta que el equipo la valide con fecha de vigencia.

## Registro de validación

| Campo | Valor pendiente |
| --- | --- |
| Responsable de validación | Persona del equipo, por definir |
| Fecha de validación | Por definir |
| Versión de la política de datos | Por definir |
| Versión de los términos de convocatoria | Por definir |
| URL oficial de inscripción | Por definir |
| Espacios aprobados para la sede | Por definir |

## Checklist para publicar una entrada

- [ ] La fuente fue revisada.
- [ ] El contenido fue aprobado por el equipo.
- [ ] La respuesta no contiene información temporal sin fecha de vigencia.
- [ ] Los enlaces fueron comprobados.
- [ ] La entrada tiene responsable y fecha de revisión.
- [ ] El estado cambió a `approved`.
