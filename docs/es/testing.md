# Pruebas y CI

Solo el backend tiene una **suite de pruebas automáticas en CI**. Los cambios se validan con cinco workflows de GitHub Actions que compilan y analizan el código y prueban el backend, y con una verificación manual del flujo de la experiencia. Cada workflow corre en cada pull request y push a `dev` y `main`; todos salvo Web CI solo cuando el cambio toca sus archivos.

## Workflows

| Workflow | Rutas que lo disparan | Pasos |
| --- | --- | --- |
| Web CI | Todo pull request y push | Instala Bun 1.4.4, ejecuta `bun install --frozen-lockfile` y `bun run build`, que verifica tipos y compila la app |
| Godot Check | `apps/godot/**`, los scripts y el workflow de Godot | Descarga Godot 4.8, importa el proyecto y analiza cada archivo GDScript fuera de `addons/` con `--check-only`, fallando ante cualquier error de análisis o compilación |
| Godot Web Build | `apps/godot/**`, los scripts y el workflow de Godot, o una ejecución manual | Importa el proyecto, escribe la URL del backend, exporta la build Web y la sube como artefacto durante 7 días |
| Godot App Builds | Un tag `v*`, cambios en sus scripts o en el actualizador, o una ejecución manual | Exporta el juego para Windows, Linux y Android; un tag también publica la release, ver [Despliegue](deployment.md#builds-de-escritorio-y-android) |
| Backend CI | `apps/backend/**` y su workflow | Revisa el backend y ejecuta sus pruebas contra PostgreSQL 16. Después construye la imagen de `apps/backend/Dockerfile`, aplica las migraciones con ella y espera su `/health`. Un push a `dev` o `main` también publica la imagen, ver [Despliegue](deployment.md#imagen-del-backend) |
| docs | `docs/**`, `mkdocs.yml`, `requirements.txt` | `mkdocs build --strict` y despliegue en GitHub Pages en `main` y `dev` |

Los workflows de Godot comparten los scripts de `.github/scripts/`:

| Script | Propósito |
| --- | --- |
| `godot-prepare-project.sh` | Quita de `project.godot` la entrada del plugin Godot AI y su autoload, para que el CI nunca inicie su servidor, y ejecuta la primera importación. La importación de Godot a veces se queda bloqueada, así que se inicia de nuevo a los 3 minutos, hasta tres veces |
| `godot-check-scripts.sh` | Analiza cada script e imprime una línea `OK` por archivo |
| `godot-set-backend-url.sh` | Escribe `RIWI_BACKEND_URL` en los ajustes del proyecto; ver [Despliegue](deployment.md#url-del-backend) |
| `godot-export-web.sh` | Escribe el preset de exportación Web, que no está versionado, y exporta una build release sin hilos y sin el addon Godot AI |
| `godot-export-desktop.sh` | Escribe los presets de Windows y Linux y exporta un archivo para cada uno |
| `godot-set-android-sdk.sh` | Indica a Godot dónde están Java y el Android SDK del runner |
| `godot-export-android.sh` | Escribe el preset de Android y exporta un APK firmado |
| `godot-export-filter.sh` | Lista de los archivos que ninguna build exportada lleva |
| `godot-set-version.sh` | Escribe la versión del tag de una release en los ajustes del proyecto |

El almacén de claves que firma el APK se guarda en dos secretos, ver [Despliegue](deployment.md#builds-de-escritorio-y-android).

## Comprobaciones locales

```bash
# App web: verificación de tipos y build de producción
cd apps/web && bun run build

# Juego: analizar cada script, con GODOT apuntando al ejecutable
GODOT=/ruta/a/godot bash .github/scripts/godot-check-scripts.sh apps/godot

# Documentación
mkdocs build --strict
```

Ejecuta la comprobación del juego desde la raíz del repositorio. No modifica `project.godot`, a diferencia del script de preparación, que lo edita y está pensado solo para el CI.

## Verificar la experiencia a mano

El flujo de arranque depende del almacenamiento del navegador, así que se verifica jugándolo. El overlay de depuración (`F1`) y la consola muestran el UUID, el último guardado y las líneas con prefijo `[Experience]`.

| # | Escenario | Resultado esperado |
| --- | --- | --- |
| 1 | Primera visita | El visitante arranca en el punto de respawn sin aviso, se crea un UUID y la primera posición se guarda de inmediato |
| 2 | Caminar y girar, y esperar unos segundos | Solo se guarda progreso nuevo al moverse o girar; el overlay muestra el tiempo desde el último guardado |
| 3 | Recargar y elegir **Continuar** | El visitante vuelve a la posición, el giro y la inclinación de cámara guardados |
| 4 | Recargar y elegir **Empezar de nuevo** | El visitante arranca en el punto de respawn y el nuevo inicio reemplaza el progreso anterior |
| 5 | Subir `application/config/version` y recargar | Solo se ofrece **Empezar de nuevo**, con el mensaje de la versión anterior |

En un móvil, comprueba además que aparecen los controles táctiles, que se pueden tocar los botones del aviso y que arrastrar en la mitad derecha gira la cámara.
