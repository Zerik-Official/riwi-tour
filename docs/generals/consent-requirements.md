# Requisitos de consentimiento del formulario de interés

**Estado:** aprobado por el equipo de RIWI, según comunicó Aleja el 2026-12-23. Quedan abiertas la decisión 6, que no bloquea el aviso, y la 10, posterior a esa aprobación. Issue #15.

Define qué se le informa a la persona, qué acepta y qué se guarda cuando envía el formulario de interés. Aplica por igual al formulario web (#14) y al de la experiencia 3D (#31), que envían a `POST /registrations` (#16).

Este documento no es asesoría legal. Cualquier cambio en el aviso o en las decisiones lo aprueba RIWI.

## 1. Reglas

1. **Dos permisos separados.** Aceptar la analítica no autoriza el tratamiento de datos personales, ni al revés.
2. **Un solo texto.** La web y la experiencia muestran el mismo aviso y envían su versión en `terms_version`.
3. **Aceptación explícita.** La casilla empieza sin marcar y el botón de envío queda desactivado hasta marcarla.
4. **Informar antes de pedir.** El aviso se puede leer completo antes de aceptar, y abrirlo no borra lo escrito.
5. **Sin promesas.** Ningún texto da a entender que enviar el formulario garantiza la admisión, una beca o un cupo.
6. **Solo lo necesario.** No se piden datos fuera de la tabla de la sección 3.
7. **Uso limitado.** Los datos solo se usan para las finalidades del aviso. Un uso nuevo requiere una versión nueva y otra aceptación.

## 2. Los dos permisos

| | Analítica | Datos personales |
| --- | --- | --- |
| Cuándo se pide | Antes de crear el UUID o enviar eventos | Al enviar el formulario |
| ¿Es obligatorio? | Sí, para entrar a la experiencia 3D (decisión 10). No para ver la página ni para el formulario web | Sí, para registrarse |
| Qué cubre | Eventos de uso, UUID y progreso en el navegador | Los campos de la sección 3 |
| Qué se guarda | La decisión, en el navegador | Versión, fecha y origen, en el backend |
| Dónde se define | `docs/es/analytics-contract.md` | Este documento |

**Cuando se cruzan.** Si la persona aceptó la analítica y luego se registra, `visitor_uuid` une su recorrido con su registro. Desde ese momento, y mientras dure el vínculo, esos eventos dejan de ser anónimos. Por eso el aviso lo informa. Sin permiso de analítica no hay UUID y el campo no se envía.

## 3. Datos del formulario

Los campos coinciden con los del [formulario oficial](https://join.riwi.io/register), revisado el 23 de diciembre de 2026.

| Campo | Para qué se usa | Quién lo ve | Conservación |
| --- | --- | --- | --- |
| `first_name`, `last_name` | Identificar a la persona y dirigirse a ella | Rol `admin` y equipo de admisiones | 12 meses |
| `email` | Contactarla, confirmar el registro (#56) y evitar duplicados | Rol `admin`, equipo de admisiones y proveedor de correo | 12 meses |
| `document_type`, `document_number` | Evitar duplicados y verificar la identidad en solicitudes sobre los datos (#22) | Rol `admin` y equipo de admisiones | 12 meses |
| `phone` | Contactarla por WhatsApp sobre su interés (#56) | Rol `admin` y equipo de admisiones | 12 meses |
| `birth_date` | Comprobar la edad mínima | Rol `admin` y equipo de admisiones | 12 meses |
| `campus_interest` | Dirigir el registro a la sede correcta | Rol `admin` y equipo de admisiones. En métricas, solo como conteo | 12 meses |

Datos que se agregan sin que la persona los escriba:

| Dato | Para qué se usa | Quién lo ve | Conservación |
| --- | --- | --- | --- |
| `terms_version`, fecha y `source` | Probar qué se aceptó, cuándo y desde dónde | Rol `admin` | Igual que el registro (decisión 6) |
| `source_ref` | Saber desde qué computador del juego se envió | Rol `admin` | Igual que el registro |
| `visitor_uuid` | Relacionar el recorrido con el registro | Rol `admin` | El vínculo, igual que el registro. Los eventos brutos, 30 días |

- Los **12 meses** se cuentan desde el envío (decisión 3). Los 30 días de los eventos ya están en el contrato de analítica.
- El rol `analyst` (#18) solo ve métricas agregadas, nunca estos datos.
- Ninguno de los campos es un dato sensible según el artículo 5 de la Ley 1581. No se debe agregar un campo de texto libre, porque podría recibirlos.
- Estos datos nunca van a eventos, logs, `localStorage` ni al asistente.

### Campos que no se piden

La convocatoria oficial también exige edad, sexo, nivel educativo, situación laboral y residencia. **Se quedan en el proceso oficial de inscripción de RIWI**, porque este formulario solo registra interés.

Es la decisión 8, y coincide con lo que ya usan `product-scope.md` y la issue #16.

## 4. Versiones del aviso

- **Formato:** `AAAA-MM-DD`, la fecha en que entra en vigor. Español e inglés comparten versión y se publican juntos.
- **Texto inmutable:** una versión publicada no se edita. Cualquier cambio de contenido crea otra.
- **Historial:** de cada versión se conservan el texto en ambos idiomas, la fecha de inicio y la de retiro. No se borran mientras exista un registro que las use.
- **`2026-01`:** es el texto provisional que muestra hoy el juego. El backend de producción no debe aceptarlo.

### Qué hace el backend (#16)

1. Rechaza con `422` un envío sin `terms_accepted: true` o con una versión desconocida o retirada.
2. Guarda en `consents` la versión, el origen y la fecha **del servidor**, en la misma transacción que el registro.
3. Tras publicar una versión, acepta la anterior durante 7 días (propuesta), porque puede haber juegos en caché. Si cambian el responsable o las finalidades, no hay margen.

### Qué hacen los clientes (#14 y #31)

1. Muestran la versión vigente y envían exactamente la que mostraron.
2. Si el backend rechaza la versión, conservan lo escrito, desmarcan la casilla y piden aceptar el texto nuevo.
3. Muestran el aviso resumido junto a la casilla y un enlace al completo. En la web se abre en otra pestaña; en el juego, en un panel que vuelve al formulario.
4. El texto se lee bien en móvil y la casilla se puede usar con teclado y lector de pantalla.

## 5. Textos propuestos

Solo queda entre corchetes la fecha de publicación. No publicar sin ella.

### Casilla

> **ES:** He leído el aviso de privacidad y autorizo el tratamiento de mis datos personales para que RIWI me contacte sobre mi interés en la formación.

> **EN:** I have read the privacy notice and I authorize the processing of my personal data so that RIWI can contact me about my interest in the training.

### Junto al botón de envío

> **ES:** Este formulario registra tu interés. No es la inscripción oficial y no garantiza la admisión ni un cupo.

> **EN:** This form registers your interest. It is not the official application and does not guarantee admission or a place.

### Aviso de privacidad (español)

> **Aviso de privacidad del formulario de interés**
> Versión [AAAA-MM-DD]
>
> **Quién es responsable de tus datos.** RIWI S.A.S., NIT 901655483-3. Calle 16 # 55-129, Centro Comercial de Moda Outlet, Medellín, Antioquia. Correo: administracion@riwi.io. Teléfono: 301 702 2260.
>
> **Qué datos recogemos.** Nombre, apellido, correo, tipo y número de documento, teléfono, fecha de nacimiento y sede de interés. También guardamos la versión de este aviso, la fecha y el lugar desde donde lo aceptaste.
>
> **Para qué los usamos.** Para registrar tu interés, contactarte por WhatsApp o correo sobre la formación de RIWI, comprobar la edad mínima, evitar registros duplicados y atender solicitudes sobre tus datos.
>
> **Tu recorrido por la experiencia.** Si aceptaste la analítica, relacionamos tu recorrido con este registro. Si no la aceptaste, no lo hacemos. Puedes registrarte igual.
>
> **Quién puede verlos.** Solo el personal autorizado de RIWI. Tu registro se guarda en un servidor propio. Para contactarte usamos un servicio de correo (Resend) y WhatsApp, que reciben solo los datos necesarios y pueden estar fuera de Colombia. No vendemos tus datos.
>
> **Cuánto tiempo los guardamos.** 12 meses desde el envío. Después los eliminamos, salvo que una ley exija conservarlos.
>
> **Tus derechos.** Puedes conocer, actualizar y corregir tus datos, pedir prueba de esta autorización, saber cómo los usamos, retirar tu autorización y pedir que los eliminemos. También puedes presentar una queja ante la Superintendencia de Industria y Comercio.
>
> **Cómo ejercerlos.** Escribe a administracion@riwi.io e indica tu nombre, tu documento, el correo con el que te registraste y qué necesitas. La política explica qué documentos debes adjuntar. Respondemos las consultas en máximo 10 días hábiles y los reclamos en máximo 15. Si necesitamos más tiempo, te avisaremos.
>
> **Edad.** Este formulario es para personas de 18 años o más.
>
> **Esto no es una inscripción.** Enviar el formulario no garantiza la admisión, una beca ni un cupo.
>
> Consulta la [Política de Tratamiento de Datos Personales](https://riwi.io/terminos/). Si este aviso cambia, publicaremos una versión nueva.

### Privacy notice (English)

> **Privacy notice of the interest form**
> Version [YYYY-MM-DD]
>
> **Who is responsible for your data.** RIWI S.A.S., tax ID (NIT) 901655483-3. Calle 16 # 55-129, Centro Comercial de Moda Outlet, Medellín, Antioquia, Colombia. Email: administracion@riwi.io. Phone: +57 301 702 2260.
>
> **What we collect.** First name, last name, email, document type and number, phone, birth date and campus of interest. We also store the version of this notice, the date and the place where you accepted it.
>
> **What we use it for.** To register your interest, contact you by WhatsApp or email about RIWI training, check the minimum age, avoid duplicate registrations and answer requests about your data.
>
> **Your visit to the experience.** If you accepted analytics, we link your visit to this registration. If you did not, we do not. You can register either way.
>
> **Who can see it.** Only authorized RIWI staff. Your registration is stored on our own server. To contact you we use an email service (Resend) and WhatsApp, which receive only the data they need and may be outside Colombia. We do not sell your data.
>
> **How long we keep it.** 12 months from submission. Then we delete it, unless a law requires us to keep it.
>
> **Your rights.** You can access, update and correct your data, ask for proof of this authorization, know how we use it, withdraw your authorization and ask us to delete it. You can also file a complaint with the Superintendencia de Industria y Comercio, the Colombian data protection authority.
>
> **How to use them.** Write to administracion@riwi.io with your name, your document, the email you registered with and what you need. The policy explains which documents to attach. We answer inquiries within 10 business days and claims within 15. If we need more time, we will tell you.
>
> **Age.** This form is for people aged 18 or older.
>
> **This is not an application.** Submitting the form does not guarantee admission, a scholarship or a place.
>
> Read the [Personal Data Processing Policy](https://riwi.io/terminos/) (in Spanish). If this notice changes, we will publish a new version.

## 6. Qué hay que cambiar en el producto

La web ya pide solo el permiso de analítica, envía la decisión real al juego, no registra nada antes de aceptar y enlaza la política. Falta:

| Dónde | Hoy | Debe quedar | Issue |
| --- | --- | --- | --- |
| `terms_notice.gd` | Texto provisional `2026-01`. Dice que los datos no se usan para la analítica, pero se envía `visitor_uuid` | Texto y versión aprobados | #15 |
| `birth_date.gd` | Permite elegir edades desde los 10 años | Mínimo 18 años | #16 |
| Formulario web | No existe | Cumplir este documento | #14 |

## 7. Decisiones

**Aprobada:** el equipo de RIWI la confirmó. **Pendiente:** falta definirla.

| # | Decisión | Valor | Motivo | Estado |
| --- | --- | --- | --- | --- |
| 1 | Responsable de los datos | RIWI S.A.S., NIT 901655483-3 | Es el responsable que nombra la política publicada, enlazada en el aviso. La convocatoria del formulario oficial la firma otra entidad, la Fundación para la Educación y Desarrollo RIWI | Aprobada |
| 2 | Edad mínima | 18 años | La convocatoria vigente pide de 18 a 28 años. Los datos de menores exigen la autorización de su representante legal, y este formulario no tiene cómo pedirla | Aprobada |
| 3 | Conservación de los registros | 12 meses desde el envío | La política publicada no indica un plazo | Aprobada |
| 4 | Canal de contacto (#22) | `administracion@riwi.io` | Es el canal que la política publica para consultas, reclamos y supresión. Pide solicitudes escritas, con firma y copia del documento | Aprobada |
| 5 | Número de documento | Se mantiene | Lo piden el formulario oficial y el contrato de #16, que lo usa para detectar duplicados. Es el dato de mayor riesgo: solo lo ven los roles de la sección 3 | Aprobada |
| 6 | Prueba de aceptación al borrar un registro | Sin definir | #22 pide borrarla con el registro, pero la ley obliga a guardar prueba de la autorización. No bloquea el aviso, que ya informa esa excepción. Sí bloquea #22 | Pendiente: área legal de RIWI |
| 7 | Alojamiento y proveedores que reciben datos | El backend y la base de datos se alojan en un servidor propio, sin un proveedor externo. Resend para el correo y WhatsApp para el contacto (#56) | Reduce quién accede a los datos. RIWI queda a cargo de la seguridad del servidor: HTTPS, acceso restringido, copias de seguridad cifradas y borrado a los 12 meses. Si se cambia a un proveedor externo, hay que publicar otra versión del aviso | Aprobada |
| 8 | Edad, sexo, nivel educativo, situación laboral y residencia | Quedan en el proceso oficial de RIWI | Este formulario solo registra interés | Aprobada |
| 9 | Quién aprueba el texto y sus cambios | Maria Alejandra | Ya aprueba el contenido del asistente | Aprobada |
| 10 | Analítica al entrar a la experiencia 3D | Obligatoria. Quien no la acepta puede ver la página, pero no entrar. El permiso se puede retirar en el pie de página | El equipo necesita medir todas las visitas a la experiencia. La ley pide que la autorización sea libre, así que falta confirmar que se puede exigir | Pendiente: RIWI y su área legal |

Los términos de la convocatoria oficial **no sirven como texto de este formulario**. Son de un proyecto específico, con inscripciones del 23 de noviembre al 31 de diciembre de 2026, y su aceptación implica participar en un proceso de selección.

## 8. Fuentes

Consultadas el 23 de diciembre de 2026.

- [Política de Tratamiento de Datos Personales de RIWI](https://riwi.io/terminos/), vigente desde el 22 de abril de 2025.
- [Formulario oficial de RIWI](https://join.riwi.io/register) y los términos que muestra.
- [Ley 1581 de 2012](https://www.funcionpublica.gov.co/eva/gestornormativo/norma.php?i=49981): datos sensibles (art. 5), menores (art. 7), derechos (art. 8), autorización (art. 9), deber de informar (art. 12), consultas y reclamos (arts. 14 y 15), transferencias al exterior (art. 26).
- [Decreto 1377 de 2013](https://www.funcionpublica.gov.co/eva/gestornormativo/norma.php?i=53646): finalidades y cambios (art. 5), prueba de la autorización (art. 8), supresión (art. 9), conservación (art. 11), menores (art. 12), contenido del aviso (art. 15).

## 9. Criterios de la issue #15

| Criterio | Estado |
| --- | --- |
| Finalidad, acceso y conservación de cada campo | Cumplido |
| Política y términos enlazados | Definido. Falta implementarlo |
| Analítica separada de los datos personales | Implementado en la web. Falta el formulario web (#14) |
| Versiones guardadas, con historial y rechazo de desconocidas | Definido. Falta implementarlo (#16) |
| No se da a entender que se garantiza la admisión | Cumplido en los textos. Falta implementarlos |
| Decisión sobre los campos adicionales | Cumplido (decisión 8) |
| Canal de acceso, corrección y eliminación | Cumplido en el texto (decisión 4) |
