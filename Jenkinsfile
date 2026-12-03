// Plantilla: reemplaza los TODO según el stack de cada proyecto.
// Flujo: pruebas (contenedor efímero) -> imágenes -> escaneo Trivy -> prueba de humo -> publicación (solo main).
pipeline {
  agent any

  triggers {
    // Consulta GitHub cada ~5 min y construye solo si hay commits nuevos en la rama de la tarea.
    // Jenkins es local: un webhook exigiría el plugin github y un túnel público.
    pollSCM('H/5 * * * *')
  }

  stages {

    stage('Pruebas backend') {
      // Equivalente al job api-tests de .github/workflows/ci.yml (Python 3.12, pip, pytest + cobertura)
      // Un parámetro por línea: en una sola, Groovy lo lee como image(...).reuseNode(...)
      agent {
        docker {
          image 'python:3.12-slim'
          reuseNode true
        }
      }
      environment {
        // Caché de pip entre builds, como "cache: pip" en GitHub Actions.
        // Queda fuera de virtual-catalog-api/, así que no entra en el contexto de la imagen.
        PIP_CACHE_DIR = "${WORKSPACE}/.pip-cache"
      }
      steps {
        dir('virtual-catalog-api') {
          // venv limpio en cada build: entorno nuevo como en Actions y sin depender
          // del usuario con el que Jenkins arranque el contenedor
          sh 'python -m venv --clear .venv'
          sh '.venv/bin/pip install -r requirements.txt'
          sh '.venv/bin/pytest -v --cov=app --cov-report=term-missing --junitxml=test-results/junit.xml'
        }
      }
      post {
        always {
          // Publica los resultados en la vista del build (no existe en el workflow de Actions)
          junit allowEmptyResults: true, testResults: 'virtual-catalog-api/test-results/*.xml'
        }
      }
    }

    stage('Construir imágenes') {
      steps {
        sh 'docker build -t backend-ci:${BUILD_NUMBER} ./virtual-catalog-api'
        // Mismo build-arg que GitHub Actions y CircleCI (estándar común)
        sh 'docker build --build-arg PUBLIC_API_URL=http://localhost:8000/api/v1 -t frontend-ci:${BUILD_NUMBER} ./shoes-web-app'
      }
    }

    stage('Escaneo de seguridad (Trivy)') {
      steps {
        // La lógica (imagen fijada por digest, reporte HIGH y CRITICAL, fallo solo con CRITICAL)
        // vive en scripts/trivy-scan.sh, compartido con GitHub Actions y CircleCI.
        // El volumen trivy-cache (valor por defecto del script) guarda la base de datos entre builds.
        sh 'scripts/trivy-scan.sh backend-ci:${BUILD_NUMBER} frontend-ci:${BUILD_NUMBER}'
      }
    }

    stage('Prueba de humo') {
      steps {
        // Comprueba que el build arranca y que sus piezas se conectan (scripts/smoke-test.sh,
        // compartido con GitHub Actions y CircleCI). El número de build es el sufijo único.
        sh 'scripts/smoke-test.sh backend-ci:${BUILD_NUMBER} frontend-ci:${BUILD_NUMBER} ${BUILD_NUMBER}'
      }
    }

    stage('Publicar imágenes') {
      // Solo main. En un job de pipeline simple "when { branch }" no sirve (es de multibranch):
      // se compara GIT_BRANCH, que define el checkout.
      when {
        expression { env.GIT_BRANCH == 'origin/main' }
      }
      steps {
        // registry-creds: credencial "Username with password" (usuario y token de Docker Hub)
        withCredentials([usernamePassword(credentialsId: 'registry-creds',
                                          usernameVariable: 'REGISTRY_USER',
                                          passwordVariable: 'REGISTRY_TOKEN')]) {
          sh '''
            set +x
            api=$REGISTRY_USER/virtual-catalog-api-jenkins:$GIT_COMMIT
            web=$REGISTRY_USER/virtual-catalog-web-jenkins:$GIT_COMMIT

            # Sesión en una carpeta temporal: el login no queda guardado en el Jenkins
            export DOCKER_CONFIG=$(mktemp -d)
            cleanup() {
              docker logout >/dev/null 2>&1 || true
              rm -rf "$DOCKER_CONFIG"
              docker rmi "$api" "$web" >/dev/null 2>&1 || true
            }
            trap cleanup EXIT

            # El token entra por stdin: no aparece en el log ni en la lista de procesos
            echo "$REGISTRY_TOKEN" | docker login -u "$REGISTRY_USER" --password-stdin

            docker tag backend-ci:$BUILD_NUMBER "$api"
            docker tag frontend-ci:$BUILD_NUMBER "$web"
            docker push "$api"
            docker push "$web"
          '''
        }
      }
    }
  }

  post {
    always {
      sh 'docker image prune -f || true'
    }
  }
}
