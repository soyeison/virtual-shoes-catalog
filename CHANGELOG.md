# Historial de cambios

Todos los cambios relevantes de este proyecto se documentan en este archivo.

El formato sigue [Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/) y las versiones siguen el [versionado semántico](https://semver.org/lang/es/). Mientras la versión mayor sea `0`, el proyecto está en desarrollo inicial y una versión menor puede incluir cambios incompatibles; se señalan como **Incompatible**.

Cada versión corresponde a una entrega.

## [0.3.0] - 2026-12-05

Tercera entrega: el mismo pipeline en Jenkins, GitHub Actions y CircleCI, con publicación de imágenes.

### Añadido

- Scripts comunes de escaneo (`scripts/trivy-scan.sh`) y prueba de humo (`scripts/smoke-test.sh`) para las tres herramientas (`153bafa`, #2).
- GitHub Actions: escaneo con Trivy, prueba de humo y publicación en GHCR desde `main` (`999f7f9`, #2).
- Jenkins: disparador automático con Poll SCM cada 5 minutos (`942c153`, #2).
- Jenkins: publicación de las imágenes en Docker Hub desde `main` (`d47ccbc`, #3).
- CircleCI: pipeline con pruebas, construcción, escaneo, prueba de humo y publicación en Docker Hub desde `main` (`c624d07`, #3).

### Cambiado

- Jenkins usa los scripts comunes y construye la web con el mismo `PUBLIC_API_URL` que las otras herramientas (`942c153`, #2).
- GitHub Actions construye las dos imágenes en un solo job, para publicar exactamente las que se escanearon y probaron (`999f7f9`, #2).
- Las imágenes publicadas se etiquetan con el SHA completo del commit (#2, #3).

### Corregido

- La caché de la base de datos de Trivy no se podía guardar en GitHub Actions por permisos de archivos (`c9ecfd4`, #3).

### Seguridad

- La imagen web de ejecución ya no incluye `npm`, lo que elimina una vulnerabilidad crítica de `cross-spawn` heredada de la imagen base (`13a1d2c`, #2).

### Pruebas del pipeline

- Se rompió un test a propósito y se restauró, para registrar un build fallido y su corrección. No deja cambios en el código (`b108047`, `bb17310`, #4).

## [0.2.0] - 2026-11-24

Segunda entrega: integración continua con Jenkins, configuración por entorno y escaneo de vulnerabilidades.

### Añadido

- Servicio Jenkins configurado como código en Docker Compose (`3dcae12`, #1).
- Pipeline de Jenkins con pruebas de la API, construcción de imágenes y prueba de humo (`75e9e74`, #1).
- Etapa de escaneo con Trivy que bloquea solo ante vulnerabilidades críticas (`010d73e`, #1).
- Endpoints de salud *liveness* y *readiness* en la API (`91f5de2`, #1).
- Configuración de JWT y de la región S3 desde variables de entorno (`cdb71c4`, #1).
- Guía de Jenkins y de la configuración de la tarea (`4797f40`).

### Cambiado

- **Incompatible:** Docker Compose toma los secretos y la configuración de un `.env` en la raíz, necesario para levantar los servicios (`56e4e72`, #1).
- La prueba de humo genera el secreto JWT en cada ejecución, y GitHub Actions lee la URL de la API web de las variables del repositorio (`7c258fa`, #1).
- Documentación actualizada sobre secretos, endpoints de salud, requisitos de Astro y Node, y puesta en marcha de la API (`981b6d0`, `db45890`, `a8aceea`, `d807d4a`).
- Los reportes JUnit se excluyen de git y del contexto de Docker (`2874ca7`, #1).

### Corregido

- El pipeline de Jenkins fallaba por la sintaxis del agente Docker y por requerir el plugin Timestamper (`d105fe0`, `f717a5f`, #1).

### Seguridad

- PyJWT actualizado a 2.15.1 por una vulnerabilidad crítica (`855c93b`, #1).
- **Incompatible:** Astro actualizado a la versión 7 por una vulnerabilidad crítica de ejecución remota de código en AVIF; sube la versión mínima de Node (`555ad0f`, #1).

## [0.1.0] - 2026-11-09

Primera entrega: monorepo con la API y la web, ejecución con Docker y primer flujo de integración continua.

### Añadido

- Monorepo con la API de catálogo (`virtual-catalog-api`) y la aplicación web (`shoes-web-app`) (`dbea3dd`, `d4a231f`).
- Dockerfiles de la API y la web, y Docker Compose en la raíz del monorepo (`39ad1d5`, `41e4be0`, `6026d5e`).
- Flujo de GitHub Actions que ejecuta las pruebas de la API y construye las imágenes (`454adba`).
- Documentación de la API, la web, la arquitectura y Docker (`7899820`, `6b359f1`, `5f42736`, `fa9786e`).

### Cambiado

- Configuración de la API centralizada con `pydantic-settings` (`a052bf6`).
- La base de datos SQLite se movió a `data/` y dejó de versionarse (`8e1bb25`).
- La web renderiza la portada bajo demanda con el adaptador de Node y usa una URL interna de la API en el servidor (`8fe3a14`, `28f50be`).
- **Incompatible:** MinIO se reemplazó por RustFS, y la configuración de almacenamiento pasó a nombres S3 genéricos (`4989541`, `9286b47`, `930a788`, `766b46a`, `c295833`).

[0.3.0]: https://github.com/soyeison/virtual-shoes-catalog/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/soyeison/virtual-shoes-catalog/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/soyeison/virtual-shoes-catalog/releases/tag/v0.1.0
