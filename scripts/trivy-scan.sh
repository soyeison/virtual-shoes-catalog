#!/usr/bin/env bash
# Escaneo de vulnerabilidades con Trivy, común a Jenkins, GitHub Actions y CircleCI.
#
# Uso:   scripts/trivy-scan.sh <imagen> [<imagen> ...]
#
# Por cada imagen hace dos pasadas:
#   1. Reporte HIGH y CRITICAL (no bloquea): queda en el log.
#   2. Comprobación solo de CRITICAL: anota la imagen si encuentra alguna.
# Escanea todas las imágenes antes de fallar.
#
# Código de salida:
#   0  sin vulnerabilidades CRITICAL
#   1  hay vulnerabilidades CRITICAL
#   2  el escaneo no pudo ejecutarse (Docker caído, sin red para la base de datos, imagen inexistente...)
#
# Variables opcionales:
#   TRIVY_IMAGE  Imagen de Trivy. Por defecto, la versión fijada por digest.
#   TRIVY_CACHE  Dónde guarda Trivy su base de datos: un volumen de Docker (Jenkins) o una
#                carpeta con ruta absoluta (Actions, CircleCI). Por defecto, el volumen trivy-cache.
set -u

# Fijada por digest: en marzo de 2026 se publicaron imágenes maliciosas de Trivy en
# Docker Hub (incluida "latest"). Una etiqueta se puede reapuntar; un digest no.
TRIVY_IMAGE="${TRIVY_IMAGE:-aquasec/trivy:0.76.2@sha256:8f6bb947dbc528902e11f2f5be52f7b519f6a39d5d148f41166f2040499768fb}"
TRIVY_CACHE="${TRIVY_CACHE:-trivy-cache}"

# Código con el que Trivy avisa de que encontró CRITICAL. Distinto de 1 (error de Trivy)
# para no confundir "hay vulnerabilidades" con "no se pudo escanear".
CODIGO_CRITICAL=10

if [ "$#" -eq 0 ]; then
  echo "Uso: $0 <imagen> [<imagen> ...]" >&2
  exit 2
fi

# label=disable: en Fedora/RHEL, SELinux impide usar el socket de Docker dentro del contenedor.
trivy() {
  docker run --rm \
    --security-opt label=disable \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v "$TRIVY_CACHE":/root/.cache/ \
    "$TRIVY_IMAGE" image "$@"
}

# Trivy corre como root. Si la caché es una carpeta (Actions, CircleCI), al terminar se devuelve
# la propiedad al usuario del runner: sin esto no puede leerla para guardarla entre ejecuciones.
devolver_cache() {
  case "$TRIVY_CACHE" in
    /*)
      docker run --rm --security-opt label=disable -v "$TRIVY_CACHE":/cache \
        --entrypoint chown "$TRIVY_IMAGE" -R "$(id -u):$(id -g)" /cache ||
        echo "Aviso: no se pudo cambiar el propietario de $TRIVY_CACHE"
      ;;
  esac
}
trap devolver_cache EXIT

criticas=""
errores=""
for img in "$@"; do
  echo "===== Reporte de $img (HIGH y CRITICAL, no bloquea) ====="
  if ! trivy --severity HIGH,CRITICAL --exit-code 0 "$img"; then
    errores="$errores $img"
    continue
  fi

  trivy --quiet --severity CRITICAL --exit-code "$CODIGO_CRITICAL" --format table --output /dev/null "$img"
  case $? in
    0) ;;
    "$CODIGO_CRITICAL") criticas="$criticas $img" ;;
    *) errores="$errores $img" ;;
  esac
done

# Para aceptar a conciencia una CRITICAL sin arreglo, agrega su ID a un .trivyignore.
if [ -n "$errores" ]; then
  echo "Escaneo fallido: no se pudo escanear:$errores"
  exit 2
fi
if [ -n "$criticas" ]; then
  echo "Escaneo fallido: vulnerabilidades CRITICAL en:$criticas (ver el reporte de arriba)"
  exit 1
fi
echo "Escaneo superado: sin vulnerabilidades CRITICAL"
