# Eventos de analítica

Este documento define el contrato de eventos de analítica de RIWI Tour. Es la versión en español de la issue #11. Si hay diferencias, prevalece la issue hasta que este documento se apruebe.

Los esquemas de validación están en `schemas/analytics/`:

- `event-envelope.schema.json`: formato común de todos los eventos.
- `event-catalog.json`: tipos permitidos, fuente de cada tipo y propiedades permitidas.

## 1. Principios

1. **Anonimato.** Ningún evento lleva nombre, correo, documento, teléfono, fecha de nacimiento, IP ni texto escrito por el visitante.
2. **Consentimiento primero.** Sin consentimiento de analítica no se crea identificador ni se envía ningún evento.
3. **Un solo contrato.** Web, juego y backend usan el mismo formato. Cambia el transporte, no el evento.
4. **El servidor valida el tiempo.** El juego cuenta el tiempo, pero el backend lo valida. El cliente nunca es la fuente de verdad de la duración.
5. **Idempotencia.** Un `event_id` repetido se confirma y se ignora.
6. **No bloquear al visitante.** Un fallo de analítica nunca interrumpe la experiencia.

## 2. Emisores

| Emisor | Eventos | Transporte |
|---|---|---|
| Web | Landing, asistente, consentimiento, formulario, llamadas a la acción | `POST /analytics/events` (HTTP) |
| Juego | Recorrido, salas, computadores, formulario, tiempo de juego, salida | WebSocket `/ws/experience`. Al cerrar la página, `navigator.sendBeacon` a `POST /analytics/events` |
| Backend | `lead_created`, `question_submitted`, `assistant_*`, salida sintética | Ingestión interna |

Los eventos de HTTP y de WebSocket pasan por el mismo servicio de ingestión.

## 3. Identidad y sesión

| Identificador | Descripción | Dónde vive |
|---|---|---|
| `visitor_uuid` | Identifica un navegador. Se crea solo con consentimiento de analítica | `localStorage`, clave `riwi_visitor_uuid` |
| `session_id` | Identifica una visita. Recargar la página crea una sesión nueva | Memoria del juego, o de la web si el juego no responde |

Reglas:

- El juego crea `visitor_uuid` y `session_id` después del consentimiento, y los anuncia a la web con `riwi:ready`.
- Si el juego no responde en 5 segundos, la web crea el `visitor_uuid` (si no existe) y su propio `session_id`.
- Reconectar el WebSocket, o colapsar o expandir la experiencia, mantienen la misma sesión.
- Un `session_id` pertenece a un solo `visitor_uuid`.

**Por qué hay dos identificadores.** `visitor_uuid` identifica al navegador y permite contar navegadores únicos y ver quién regresa. `session_id` identifica una visita y permite medir su duración, su rebote y su embudo. Si hubiera un solo identificador, habría que elegir entre saber quién regresa o separar las visitas.

Un `visitor_uuid` cambia si el navegador borra el almacenamiento, usa una ventana privada o cambia de dispositivo. Por eso se habla de **navegadores únicos**, no de personas únicas.

El administrador que entra al panel tiene un token de sesión propio (JWT en cookie). Ese token identifica a un administrador, no a un visitante, y no participa en la analítica. Las rutas `/admin` no generan eventos.

## 4. Formato del evento

```json
{
  "event_id": "3f6c2a1e-8b4d-4f0a-9c1e-2d7b5a9e0f11",
  "type": "room_entered",
  "occurred_at": 1797514444.055,
  "visitor_uuid": "570ec24b-d525-4905-80f5-7a95f389d068",
  "session_id": "b1d9e0c2-4a7f-4e3b-8d21-5c6f7a8b9e01",
  "source": "experience",
  "app_version": "0.1.0",
  "properties": {
    "room_id": "sala-desarrollo",
    "from_room_id": "fachada"
  }
}
```

| Campo | Obligatorio | Descripción |
|---|---|---|
| `event_id` | Sí | UUID v4 generado por el emisor |
| `type` | Sí | Tipo del catálogo (sección 6) |
| `occurred_at` | Sí | Unix en segundos, con decimales, según el emisor |
| `visitor_uuid` | Sí | Identificador del navegador |
| `session_id` | Sí | Identificador de la visita |
| `source` | Sí | `web`, `experience` o `server` |
| `app_version` | Sí | Versión del juego o de la web |
| `properties` | Según el tipo | Solo las claves permitidas para ese tipo |

## 5. Salas

`room_id` es siempre el texto de la sala. El juego guarda la sala actual como texto en `current_room`; no hay códigos numéricos ni tablas de traducción.

| `room_id` | Nombre visible |
|---|---|
| `fachada` | Fachada / recepción |
| `sala-desarrollo` | Sala de desarrollo |
| `sala-ingles` | Sala de inglés |
| `belabs` | BeLabs (área socioemocional) |
| `zonas-comunes` | Zonas comunes |

La sala de administración está bloqueada: ningún visitante entra, así que no genera eventos y no forma parte del contrato.

El cierre del recorrido no es una sala. Se registra con `experience_completed`.

## 6. Catálogo de eventos

### Landing y asistente

| Tipo | Fuente | Propiedades |
|---|---|---|
| `page_viewed` | web | `path`, `locale`, `referrer_type`, opcional `utm_source`, `utm_campaign` |
| `chat_opened` | web | `locale`, `section_id` |
| `question_submitted` | server | `message_length`, `locale`. Nunca el texto |
| `assistant_answered` | server | `outcome`, `kb_ids`, `language`, `latency_ms`, `prompt_version` |
| `assistant_fallback` | server | `reason` |
| `assistant_error` | server | `code` |
| `assistant_rated` | web | `message_id`, `helpful` |
| `assistant_link_clicked` | web | `action` |

### Experiencia 3D

| Tipo | Fuente | Propiedades |
|---|---|---|
| `experience_started` | experience | `is_new_visitor`, `load_ms`, `platform`, `device_class` |
| `experience_load_failed` | experience | `stage`, `code` |
| `experience_resumed` | experience | `saved_age_seconds`, `room_id` |
| `experience_restarted` | experience | `had_progress` |
| `room_entered` | experience | `room_id`, `from_room_id` |
| `room_exited` | experience | `room_id`, `seconds_in_room` |
| `computer_opened` | experience | `device_id` |
| `computer_closed` | experience | `device_id`, `seconds_open` |
| `connection_lost` | experience | `reason` |
| `connection_restored` | experience | `offline_seconds`, `queued_events` |
| `experience_completed` | experience | `reason`, `active_seconds`, `rooms_visited` |
| `experience_exited` | experience o server | `reason`, `active_seconds`, `last_room_id`, `synthetic` |

### Formulario, consentimiento y registro

| Tipo | Fuente | Propiedades |
|---|---|---|
| `interest_cta_clicked` | web, experience | `placement` |
| `interest_form_opened` | web, experience | `source_ref` |
| `interest_form_submitted` | web, experience | `campus_interest`, `source_ref` |
| `interest_form_failed` | web, experience | `error_codes` |
| `consent_accepted` | web, experience | `terms_version` |
| `lead_created` | server | `campus_interest`, `source` |

## 7. Tiempo de sesión

El juego tiene tres estados de actividad:

- `active`: hubo entrada (movimiento, mirar, control) en los últimos 60 segundos.
- `idle`: no hubo entrada durante 60 segundos.
- `hidden`: la pestaña no está visible, o la página colapsó la experiencia.

Cada 15 segundos, el juego envía un latido con `seq`, `active_seconds` y `state`. Los latidos salen de un temporizador del navegador, no del bucle de render, así que siguen llegando aunque la experiencia esté colapsada o en pausa, con estado `hidden`.

El servidor acepta `active_seconds` solo hasta el tiempo real transcurrido desde el latido anterior, más 2 segundos, y nunca por encima de 30.

**Desconexiones.** Mientras no hay conexión, el juego guarda **un latido por cada intervalo de 15 segundos**, en cola, y los envía en orden al reconectar, hasta 240 (una hora). Cada uno cumple la validación, y la suma de tiempo activo coincide con el tiempo real. No se envía un único latido con el total acumulado, porque el servidor lo recortaría.

Si la conexión no se recupera en 120 segundos, el servidor cierra la sesión por timeout. Si se recupera dentro de ese plazo, la sesión continúa con el mismo `session_id`.

```mermaid
sequenceDiagram
    participant G as Juego
    participant S as Backend
    G->>S: hello (visitor_uuid, session_id, client)
    S-->>G: session (heartbeat_interval_seconds, server_time)
    loop Cada 15 segundos
        G->>S: heartbeat (seq, active_seconds, state)
    end
    alt Salida normal
        G->>S: bye / experience_exited (user_exit)
    else Cierre de página
        G-->>S: beacon con experience_exited (page_closed)
    else Sin latidos 120 s
        S->>S: cierra la sesión (timeout)
        S->>S: experience_exited sintético
    end
```

Cada sesión tiene exactamente un `experience_exited`, sin importar cuántos avisos lleguen.

Definiciones:

- **Duración:** `ended_at - started_at`.
- **Tiempo activo:** suma de los segundos activos validados.
- **Rebote:** menos de 15 segundos activos y ninguna sala visitada.
- **Finalización:** la sesión tiene `experience_completed`.

## 8. Progreso

El progreso del coder se guarda **solo en el navegador**, en `localStorage` (clave `riwi_visitor_progress`). Se actualiza cada 2 segundos cuando hay cambios, y sirve para retomar la experiencia.

El servidor no guarda el progreso. La razón: la única clave posible es `visitor_uuid`, que vive en el mismo `localStorage`. Si el visitante borra el almacenamiento, pierde el progreso igual, y el registro del servidor quedaría huérfano sin utilidad. Por eso tampoco hay evento `progress_saved` ni cola de escritura de progreso.

Para medir el recorrido por salas se usan `room_entered`, `room_exited` y `last_room_id` de `experience_exited`.

## 9. Reglas de ingestión

1. `event_id` es único. Un duplicado se confirma y se ignora.
2. Solo se aceptan los tipos del catálogo. Un tipo desconocido se rechaza sin afectar al resto del lote.
3. Solo se aceptan las propiedades permitidas para cada tipo.
4. Los clientes no pueden enviar eventos `source: server`.
5. Máximo 2 KB por evento y 50 eventos por lote.
6. Un evento con datos personales se rechaza con `422` y no se guarda.
7. Las métricas usan `occurred_at` corregido, no la hora de llegada.
8. Un fallo de analítica nunca responde con error al visitante.

**Límites de frecuencia.**

- En **WebSocket**, un mensaje que supera el límite recibe un mensaje `error` con `code: rate_limited` y `retry_after_seconds` en el payload. Los mensajes HTTP no tienen cabeceras de este tipo, así que no se usa `Retry-After` en el socket.
- En **HTTP** (`POST /analytics/events`), la respuesta es `429` con cabecera `Retry-After`.

**Datos personales en el formulario.** La regla de este documento aplica a los **eventos de analítica**. El formulario de registro envía los datos a su propio endpoint de registro (#16), que los guarda con consentimiento (#15). Esos datos nunca aparecen en un evento, en `localStorage` ni en un log. El evento `interest_form_submitted` solo lleva el campo de interés y el origen.

## 10. Privacidad y retención

| Dato | Tiempo de vida |
|---|---|
| Eventos brutos | 30 días, después se borran |
| Agregados sin identificadores (conteos, embudos, promedios) | 13 meses |
| Progreso en `localStorage` | Hasta que el visitante borre el almacenamiento |

- Sin aceptar analítica no hay identificadores ni eventos. La experiencia 3D no se abre sin aceptarla; la página sí se puede ver.
- País, departamento y ciudad se calculan desde la IP al ingerir el evento. La IP se descarta y no se guarda. Los datos son **estimados**: una VPN puede cambiar el resultado.
- Los grupos con menos de 5 sesiones se ocultan en los desgloses geográficos y por sala.
- El historial del chat se guarda en el navegador con caducidad de 1 hora. La analítica nunca guarda el texto de las preguntas.

## 11. Métricas

Las métricas se calculan a partir de los eventos y se precalculan en agregados (#42). Incluyen: sesiones y navegadores únicos, tiempo activo, duración, rebote, tasa de reanudación, embudo por sala, tasa de finalización, confiabilidad, tipo de dispositivo, uso de computadores, embudo del formulario (abiertos, enviados y registros) y asistente.

## 12. Cambios pendientes en otras issues

- **#11:** actualizar el cuerpo de la issue con estas decisiones.
- **#13:** `source` acepta `server`; `session_id` obligatorio; `occurred_at` en Unix con decimales; quitar `progress_saved`.
- **#26 y #41:** quitar el progreso al servidor, la cola de escritura y los límites de progreso.
- **#12:** quitar `experience_progress`.
- **#9:** el progreso se guarda solo en el navegador.
- **#22:** el borrado de progreso es local; se mantiene la desvinculación del `visitor_uuid` en los eventos.
- **#42:** embudo del formulario, geografía y retención.
- **#5:** caducidad de 1 hora del historial del chat.
- **#21:** `current_room` como texto.
- **Web:** emitir con `event_id`, `visitor_uuid`, `session_id` y `source: web`, solo después del consentimiento.
