# Sincronización del progreso

Esta página describe cómo el juego identifica a un visitante y guarda dónde se quedó. El progreso vive **solo en el navegador**: nada de él se envía al backend.

## Por qué el progreso se queda en el navegador

La única llave para encontrar un progreso en un servidor sería el UUID del visitante, y el UUID vive en el mismo `localStorage` que el progreso. Si el visitante borra el almacenamiento, pierde ambos, así que una copia en el servidor nunca podría restaurar nada y solo dejaría filas huérfanas. Por eso el backend no guarda progreso y el WebSocket no tiene un mensaje `progress`.

## Identidad del visitante

Cada visitante se identifica con un **UUID v4** aleatorio que se genera la primera vez que abre la experiencia y se guarda en `localStorage` con la clave `riwi_visitor_uuid`. No codifica datos personales. Identifica un navegador, no a una persona.

- Un valor guardado solo se reutiliza si es un UUID v4 válido en minúsculas; cualquier otra cosa se reemplaza por uno nuevo.
- Un UUID nuevo también borra el progreso guardado, para que un visitante nunca herede el progreso de otra identidad.
- Fuera de la Web, donde no hay `localStorage`, las mismas claves se guardan en `user://local_storage.cfg`, lo que permite probar el flujo desde el editor.
- El contrato de las historias de analítica mueve la creación del UUID detrás del consentimiento de analítica (#8, #44). Hasta que esa historia llegue, el juego todavía lo crea al arrancar.

## Progreso guardado

El progreso es una instantánea inmutable de dónde está el visitante y hacia dónde mira la cámara. Se guarda en `localStorage` con la clave `riwi_visitor_progress` como JSON.

| Campo | Tipo | Significado |
| --- | --- | --- |
| `position_x`, `position_y`, `position_z` | número | Posición global del visitante, en metros |
| `rotation_r` | número | Giro del cuerpo, en radianes |
| `camera_pitch_r` | número | Ángulo arriba y abajo de la cámara, en radianes; positivo mira hacia arriba. Opcional al cargar, para que el progreso guardado antes de que existiera siga cargando, como `0` |
| `current_room` | texto | El `room_id` de la sala en la que está el visitante, como texto y sin código numérico. Hoy está vacío: el nivel exterior todavía no tiene salas |
| `last_activity_at` | número | Tiempo Unix en segundos en el que se tomó la instantánea |
| `experience_version` | texto | El valor de `application/config/version` del juego cuando se tomó la instantánea |

Una instantánea con un campo obligatorio ausente, de otro tipo o no finito se rechaza como corrupta, y el juego arranca como si no hubiera progreso.

### Cuándo se guarda

Mientras la experiencia está `active`, un temporizador muestrea al visitante cada **2 segundos**. Una muestra solo se guarda si difiere de la última guardada: el visitante se movió más de **0,05 m**, giró más de **0,01 rad** (cuerpo o cámara), o cambió de sala. Quedarse quieto no escribe nada. Un visitante nuevo, o uno que reinició, se guarda de inmediato.

## Reanudar

```mermaid
sequenceDiagram
    participant G as Juego
    participant L as localStorage
    G->>L: cargar uuid y progreso
    G->>G: aviso: continuar o empezar de nuevo
    loop cada 2 s, si cambió
        G->>L: guardar progreso
    end
```

- **Sin progreso.** El visitante arranca en el punto de respawn y no se muestra ningún aviso.
- **Continuar.** El juego coloca al visitante en la posición, el giro y la inclinación de cámara guardados.
- **Empezar de nuevo.** Se borra el progreso local, el visitante arranca en el punto de respawn y el nuevo inicio se guarda de inmediato.
- **Otra versión.** Si el progreso guardado tiene una `experience_version` distinta a la del juego en ejecución, no se ofrece continuar: la posición guardada puede no existir en el nuevo nivel, así que el aviso solo ofrece empezar de nuevo.
- El arranque no espera a ninguna red: la elección aparece de inmediato.

## Notas

- El UUID identifica un navegador, no a una persona. Perder el almacenamiento del navegador significa perder la identidad y el progreso.
- El WebSocket que lleva la sesión y la analítica de la experiencia se describe en las historias de analítica (#39, #40, #41) y en la página del [backend](services/backend.md).
