# ActivityWatch con Docker

Imagen del servidor clásico de [ActivityWatch](https://github.com/ActivityWatch/activitywatch),
incluida su interfaz web. El paquete oficial utilizado está disponible para
`linux/amd64`; otras arquitecturas no están soportadas por este Dockerfile.
Usa Debian 13 slim en las etapas de descarga y ejecución para mantener una base
actual y ligera.
Se necesitan Docker con Compose, conexión a Internet y una versión publicada
que incluya `activitywatch-<versión>-linux-x86_64.zip`.

## Inicio

```bash
docker compose up -d --build
```

Abrir <http://localhost:5600>. Los datos se guardan en el volumen Docker
`activitywatch-data` y se conservan al reiniciar o recrear el contenedor.
`docker compose down -v` elimina el volumen y todos sus datos.

## Imagen publicada

Al publicar un tag `v*` en GitHub, GitHub Actions construye y publica la imagen
`linux/amd64` en GHCR con el tag de versión y `latest`. Para descargar la última
versión:

```bash
docker pull ghcr.io/zeqk/activitywatch-docker:latest
```

También puedes usar un tag de versión, por ejemplo
`ghcr.io/zeqk/activitywatch-docker:v0.14.3`. La publicación utiliza
`GITHUB_TOKEN`; asegúrate de que el permiso de Actions para escribir paquetes
esté habilitado en el repositorio.

Para seleccionar otra versión, usar el tag de una release oficial:

```bash
ACTIVITYWATCH_VERSION=v0.13.2 docker compose up -d --build
```

También se puede construir directamente:

```bash
docker build --build-arg ACTIVITYWATCH_VERSION=v0.14.3 -t activitywatch:local .
```

El puerto del host puede cambiarse con `AW_PORT`, por ejemplo:
`AW_PORT=5601 docker compose up -d`.

## Test de humo

Requiere Bash, curl, Python 3 y Docker Compose. Construye la imagen, verifica la
API y la interfaz web, y comprueba la persistencia tras reiniciar. Utiliza un
proyecto y un volumen temporales propios, que elimina al finalizar.

```bash
bash smoke-test.sh
# Opcional: probar otra release
ACTIVITYWATCH_VERSION=v0.13.2 bash smoke-test.sh
```

## Seguridad y alcance

El servidor escucha en todas las interfaces dentro del contenedor, pero Compose
publica el puerto únicamente en `127.0.0.1` del host. La API no exige
autenticación por defecto y usa HTTP: no expongas el puerto a Internet ni a una
red no confiable. Otros contenedores con acceso a la misma red Docker también
pueden acceder a la API. Consulta la [documentación de seguridad de
ActivityWatch](https://docs.activitywatch.net/en/latest/security.html).

La imagen ejecuta solo el servidor: no recoge actividad por sí sola. Para
registrarla se necesitan watchers en el equipo que se quiera monitorizar.
