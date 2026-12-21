# Glosario

## Producto

**Visitante**
:   Persona que abre la experiencia 3D. Es anónima: no hay cuentas ni contraseñas.

**Tour**
:   El recorrido en primera persona por la sede, que se abre desde la landing tras aceptar el aviso de consentimiento.

**Asistente zorrito**
:   El zorro astronauta que responde preguntas en la landing, usando solo la base de conocimiento aprobada.

**Aviso de consentimiento**
:   El aviso de tratamiento de datos personales de la Ley 1581 de 2012 de Colombia, que el visitante debe aceptar antes de que se abra la escena 3D.

**Parámetros UTM**
:   `utm_source`, `utm_medium` y `utm_campaign` en la URL de un enlace de campaña o un código QR. La web los captura y se los pasa al juego.

**Sala**
:   Una de las seis paradas del tour por la sede. El nivel exterior todavía no tiene ninguna, así que `current_room` está vacío.

## Experiencia

**UUID del visitante**
:   El UUID v4 aleatorio que identifica a un navegador. No lleva datos personales.

**Progreso**
:   La instantánea del visitante: posición, giro, inclinación de la cámara, sala, hora y versión de la experiencia.

**Punto de respawn**
:   Donde arranca un visitante sin progreso utilizable.

**Continuar** y **empezar de nuevo**
:   Las dos opciones que se ofrecen a un visitante que regresa: seguir desde el progreso guardado, o borrarlo y arrancar desde el punto de respawn.

**Versión de la experiencia**
:   El `application/config/version` del juego. Un progreso guardado por otra versión no se puede reanudar.

**Flujo de arranque**
:   Los tres estados, `resolving`, `choosing` y `active`, que deciden dónde empieza un visitante.

**Yaw** y **pitch**
:   Los ángulos horizontal y vertical de la vista. El yaw gira el cuerpo del visitante y el pitch inclina la cámara hacia arriba o abajo.

**Backoff**
:   La espera creciente entre intentos de reconexión: 1 segundo, que se duplica hasta 15.

**Local primero**
:   El principio de que el progreso del visitante siempre se guarda en el navegador y nunca necesita al backend.

## Ingeniería

**Máquina de estados**
:   Un nodo que ejecuta un estado a la vez. Los estados le piden que cambie; nunca cambian por sí mismos.

**Exportación Web**
:   La build del proyecto de Godot para navegadores: una página HTML, JavaScript, WebAssembly y un paquete de datos.

**GL Compatibility**
:   El renderizador de Godot que funciona en Web y en hardware móvil antiguo.

**`JavaScriptBridge`**
:   La API de Godot para llamar funciones del navegador; el juego la usa para llegar a `localStorage`.

**Sky3D**
:   El addon que renderiza el cielo y el ciclo de día y noche.

**Godot AI**
:   El addon del editor que expone el editor a clientes MCP. Es una herramienta y nunca se incluye en una build.

**MCP**
:   Model Context Protocol, el estándar que permite a un cliente de IA llamar herramientas como las del editor de Godot.

**Mock**
:   Datos locales o un servidor desechable que reemplaza al backend durante el desarrollo.
