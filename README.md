# UNISABANA · Trabajo K8S

**Arquitectura de Software EFIN 2026-6 · JAVJIMEN**

Saludos API es un microservicio HTTP en Python. Devuelve un saludo por entorno, expone sondas de salud y publica el SHA del código con el que se construyó su imagen. La entrega incluye Docker, Helm, Kubernetes, GitHub Actions y Argo CD.

- [Pantallazos directos, evidencia E2E y matriz de la rúbrica](evidencia/README.md)
- [Grabación final de Javier Jiménez (3 min 05 s)](VideoExplicacionUniSabana.mp4)
- [Descargar el ZIP final desde GitHub](https://github.com/javierjimenezdp/trabajo-k8s-saludos-api/releases/tag/entrega-k8s)
- [Ejecución de verificación en GitHub Actions](https://github.com/javierjimenezdp/trabajo-k8s-saludos-api/actions/runs/49209719401)

## 1. Resultado verificado

El 13 de diciembre de 2026, un push a `main` activó la ejecución documentada en los pantallazos. El job E2E registra los cuerpos JSON que recibió por HTTP y los incorpora al resumen de GitHub Actions.

| Etapa | Resultado observado |
| --- | --- |
| `validar` | Tres pruebas HTTP exitosas. Helm validó los valores base y demo, y renderizó los manifiestos. |
| `publicar` | Construyó y probó la imagen Docker, la publicó en GHCR y escribió el digest en `chart/values-release.yaml` con un commit automático. |
| `verificar-gitops` | Creó un clúster kind, instaló Argo CD, conectó el repositorio privado, aplicó el recurso Application y verificó la API por medio del Service. Argo CD reportó `Synced Healthy` y Kubernetes mostró dos réplicas disponibles. |

| Identificador | Valor |
| --- | --- |
| Run de GitHub Actions | `49209719401` |
| Rama y evento | `main` · `push` |
| Commit de código, devuelto en `version` | `8e84bdaf9a7d09e66319292b2f834623904e884e` |
| Commit de configuración, sincronizado por Argo CD | `6a056a763e201a93866362b4ad0f5cc299469834` |
| Imagen | `ghcr.io/javierjimenezdp/trabajo-k8s-saludos-api@sha256:10ea3887686fc29927c55748966c85bcaaf8cc51f965ddc7ee7f9b9b5b2393aa` |
| Kubernetes | `saludos-demo` · Deployment y Service `saludos-api` |
| Argo CD | `argocd` · Application `saludos-api` |

El clúster de verificación se creó para esa ejecución. Los pantallazos conservan la salida original. Los paneles explicativos también documentan el run inicial del 10 de diciembre.

## 2. Arquitectura

```mermaid
flowchart LR
    DEV[Push a main] --> CI[GitHub Actions]
    CI --> REG[GHCR · imagen de Saludos API]
    CI --> GIT[Commit GitOps · digest en Git]
    GIT --> ARGO[Argo CD lee el chart y sus valores]
    ARGO --> K8S[Kubernetes aplica el Deployment y el Service]
    REG --> K8S
    CLIENTE[Cliente HTTP] --> K8S
```

- **Microservicio y escalado horizontal.** Cada réplica responde las mismas rutas HTTP y toma la configuración del entorno. La aplicación carece de estado compartido y de base de datos. Puede construirse, versionarse y desplegarse de manera independiente.
- **Descubrimiento dentro del clúster.** El Service `ClusterIP` recibe tráfico en el puerto 80 y selecciona los Pods de la instancia. El contenedor escucha en el puerto 8080.
- **Actualización gradual.** El Deployment admite una réplica adicional durante el cambio y espera réplicas listas antes de retirar las anteriores. Las peticiones pasan al Pod cuando su sonda de disponibilidad responde correctamente.
- **Configuración declarativa.** Helm renderiza los recursos a partir de valores por entorno. Git es la fuente de la configuración y Argo CD la reconcilia con Kubernetes.
- **Trazabilidad.** El SHA vincula el código con la respuesta de la API y el digest identifica el contenido de la imagen que ejecuta Kubernetes.

| Ruta | Estado | Propósito |
| --- | --- | --- |
| `GET /` | 200 | JSON con `servicio`, `mensaje`, `entorno` y `version` |
| `GET /healthz` | 200 | Sonda de vida. Devuelve `{"estado":"vivo"}`. |
| `GET /readyz` | 200 | Sonda de disponibilidad. Devuelve `{"estado":"listo"}`. |
| `GET /desconocida` | 404 | Error JSON para una ruta inexistente. |

## 3. Estructura del código

| Archivo o carpeta | Responsabilidad |
| --- | --- |
| `app.py` y `tests/test_http.py` | API HTTP y pruebas de saludo configurable, sondas y respuesta 404. |
| `Dockerfile` y `.dockerignore` | Imagen del servicio y archivos requeridos durante la construcción. |
| `chart/Chart.yaml` | Metadatos del paquete Helm. |
| `chart/values*.yaml` | Configuración base, override demo y versión desplegada. |
| `chart/templates/` | Deployment, Service y plantillas compartidas de etiquetas e imagen. |
| `gitops/application.yaml` | Origen Git, ruta del chart, rama, destino y política de sincronización. |
| `scripts/bootstrap.ps1` | Instalación de Argo CD y alta de la aplicación. |
| `scripts/smoke-image.sh`, `set_release.py` y `verify-gitops.sh` | Prueba de la imagen, persistencia del digest y comprobación E2E en Kubernetes. |
| `.github/workflows/ci-cd.yml` | Disparadores, permisos de los jobs y secuencia CI/CD. |
| `evidencia/` | Imágenes numeradas, registros seleccionados y matriz de evaluación. |

## 4. Preparar el entorno

Los siguientes comandos usan PowerShell. Ejecuta los pasos en el directorio que contiene `app.py` y el `Dockerfile`.

| Herramienta | Uso |
| --- | --- |
| Python 3.11 o posterior | Ejecutar la API y sus pruebas. La imagen y CI usan Python 3.13. |
| Docker con motor Linux | Construir y ejecutar el contenedor, o iniciar kind. |
| Helm 3 | Validar, renderizar e instalar el chart. CI usa Helm 3.19.0. |
| kubectl y kind | Acceder a Kubernetes o levantar un clúster local. CI usa kind 0.29.0 y Kubernetes 1.33.1. |
| Git y GitHub | Clonar, subir cambios y ver la ejecución de Actions. |

```powershell
python --version
docker version
helm version --short
kubectl version --client
kind version
git --version
```

Para probar solo el código basta Python. El sistema cuenta con una versión ya desplegada en la ejecución de referencia y se puede volver a desplegar siguiendo los pasos de Kubernetes.

## 5. Probar la API y Docker

### 5.1. Pruebas HTTP automatizadas

```powershell
python -m unittest discover -s tests -v
```

Resultado esperado. Tres pruebas concluyen con `OK`. La prueba de sondas comprueba los dos endpoints, la prueba de saludo valida los campos del JSON y la de ruta desconocida espera un 404.

### 5.2. Construcción y prueba del contenedor

```powershell
docker build --build-arg APP_VERSION=dev -t saludos-api:dev .
docker run --rm --read-only --name saludos-contenedor -p 127.0.0.1:8080:8080 -e ENTORNO=local -e 'SALUDO=Hola desde Docker' saludos-api:dev
```

Deja el contenedor ejecutándose. Abre otra terminal y consulta los endpoints.

```powershell
Invoke-RestMethod http://localhost:8080/ | ConvertTo-Json
Invoke-RestMethod http://localhost:8080/healthz
Invoke-RestMethod http://localhost:8080/readyz
docker exec saludos-contenedor id -u
```

La raíz responde con el mensaje `Hola desde Docker`, el entorno `local` y la versión `dev`. El UID es `10001`. El Dockerfile fija el usuario, el comando de inicio y el puerto. La opción `--read-only` comprueba que la API funciona con un sistema de archivos de solo lectura. Usa Ctrl+C en la primera terminal para detener el contenedor.

## 6. Helm y Kubernetes

### 6.1. Valores por entorno

| Campo | Base `values.yaml` | Demo `values-demo.yaml` |
| --- | --- | --- |
| Réplicas | 1 | 2 |
| Entorno | `local` | `demo` |
| Saludo | `Hola desde Kubernetes` | `Hola desde Argo CD` |
| Imagen | `saludos-api:dev` usando carga local | Se resuelve desde `values-release.yaml` por digest |
| Service | ClusterIP, puerto 80 hacia 8080 | Heredado |
| Solicitudes y límites | CPU y memoria definidos en el chart | Heredados |

Helm aplica los valores base primero, `values-demo.yaml` después y `values-release.yaml` al final. Se puede comprobar el efecto sin acceder al clúster.

```powershell
helm lint chart --strict
helm lint chart --strict -f chart/values-demo.yaml -f chart/values-release.yaml
helm template saludos-api chart
helm template saludos-api chart -f chart/values-demo.yaml -f chart/values-release.yaml
```

La salida local muestra una réplica y una etiqueta `:dev`. La salida demo muestra dos réplicas, el saludo correspondiente y la referencia de imagen `@sha256:...`. Ambos manifiestos incluyen las sondas y el Service.

### 6.2. Instalación local con Helm

Construye primero la imagen del paso 5. El clúster se llama `saludos-local`. Usa estos comandos con el puerto 8080 libre.

```powershell
kind create cluster --name saludos-local
kind load docker-image saludos-api:dev --name saludos-local
helm upgrade --install saludos-api chart --kube-context kind-saludos-local -n saludos-local --create-namespace --wait --timeout 180s
kubectl --context kind-saludos-local -n saludos-local get deployment,service,pods
kubectl --context kind-saludos-local -n saludos-local port-forward service/saludos-api 8080:80
```

En otra terminal, comprueba `Invoke-RestMethod http://localhost:8080/`. La versión local devuelve el saludo base y una réplica lista. Para personalizar el saludo local, agrega `--set-string 'config.saludo=Hola desde mi entorno'` al comando `helm upgrade --install`. En demo se obtiene el mismo efecto editando el override versionado.

## 7. CI/CD al detectar commits

El workflow debe quedar en `.github/workflows/ci-cd.yml` en la raíz del repositorio. GitHub Actions debe estar habilitado. La configuración de la rama debe permitir que el token del job de publicación escriba el commit de configuración. El job declara permisos `contents: write` y `packages: write`. El job E2E recibe permisos de lectura.

1. Al abrir un pull request hacia `main`, GitHub prueba la API, valida Helm y ejecuta la prueba de la imagen.
2. Al subir un commit a `main`, Actions ejecuta las pruebas y construye la imagen con el SHA del commit. Ejecuta el contenedor y revisa el saludo, las sondas y el UID.
3. Actions autentica en GHCR con el token del job y publica la imagen etiquetada con el SHA. El registro devuelve el digest.
4. Actions prepara `chart/values-release.yaml`, valida Helm otra vez y registra la referencia inmutable en un commit de configuración. El filtro del workflow permite restaurar exclusivamente ese archivo sin publicar una imagen nueva.
5. En un clúster conectado, Argo CD detecta el cambio Git y reconcilia el Deployment con Helm. El job E2E de este proyecto repite la instalación desde cero en un kind temporal y exige la revisión exacta, el digest, las dos réplicas, el estado de disponibilidad y el SHA de la API.

Para comprobar un cambio propio, clona el repositorio con una cuenta autorizada, realiza un cambio en la API y súbelo a `main` según las reglas del repositorio.

```powershell
git clone https://github.com/javierjimenezdp/trabajo-k8s-saludos-api.git
Set-Location trabajo-k8s-saludos-api
git switch main
git pull --ff-only
# Tras editar app.py, revisa el diff y crea el commit.
git diff -- app.py
git add app.py
git commit -m "Actualizar comportamiento de Saludos API"
git push origin main
```

Abre **Actions → Saludos API · CI/CD → Summary**. Confirma el evento `push`, la rama `main` y que las tres etapas estén en verde. La sección de verificación incluye la revisión GitOps y la respuesta esperada de la API. El SHA de `git rev-parse HEAD` antes del commit automático es el valor que debe aparecer en `version`.

## 8. Instalar Argo CD y conectar Git a un clúster propio

Usa el contexto Kubernetes del laboratorio y espera una publicación exitosa de la imagen. El repositorio de la entrega es público. Si despliegas desde una copia privada, prepara `GIT_TOKEN` con acceso de lectura para Argo CD y ejecuta los dos comandos del secreto `saludos-repo`. Para un paquete privado de GHCR, prepara `GH_USER` y `GHCR_TOKEN` con permisos de lectura. Los valores de los tokens pertenecen al clúster y al gestor, fuera de los archivos de entrega.

```powershell
kubectl config current-context
$repo = 'https://github.com/javierjimenezdp/trabajo-k8s-saludos-api.git'
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace saludos-demo --dry-run=client -o yaml | kubectl apply -f -
kubectl -n argocd create secret generic saludos-repo --from-literal=type=git --from-literal="url=$repo" --from-literal="username=$env:GH_USER" --from-literal="password=$env:GIT_TOKEN"
kubectl -n argocd label secret saludos-repo argocd.argoproj.io/secret-type=repository
kubectl -n saludos-demo create secret docker-registry ghcr-pull --docker-server=ghcr.io --docker-username="$env:GH_USER" --docker-password="$env:GHCR_TOKEN"
.\scripts\bootstrap.ps1 -RepoUrl $repo -Branch main
```

El script instala Argo CD 3.5.9, espera el CRD `Application` y aplica `gitops/application.yaml` con la URL y la rama indicadas. La aplicación lee `chart/`, carga los archivos de valores demo y de release, y apunta al namespace `saludos-demo` del mismo clúster. `selfHeal` corrige cambios manuales en los recursos administrados y `prune` retira recursos que se quitaron del estado deseado.

```powershell
kubectl -n argocd get deploy,pods
kubectl -n argocd get application saludos-api -w
```

Cuando aparezcan `Synced` y `Healthy`, sal de la observación con Ctrl+C.

```powershell
kubectl -n saludos-demo rollout status deployment/saludos-api --timeout=180s
kubectl -n saludos-demo get deployment,service,pods
kubectl -n saludos-demo get deployment saludos-api -o 'jsonpath={.spec.template.spec.containers[0].image}'
kubectl -n saludos-demo port-forward service/saludos-api 8080:80
```

En otra terminal verifica el JSON de la API.

```powershell
Invoke-RestMethod http://localhost:8080/readyz
Invoke-RestMethod http://localhost:8080/ | ConvertTo-Json
```

La respuesta demo incluye `entorno=demo`, `mensaje=Hola desde Argo CD` y el SHA del commit construido. Si necesitas reproducir una versión anterior, restaura únicamente el digest seleccionado en `chart/values-release.yaml` y deja que Argo CD sincronice ese commit. Conserva los permisos de lectura sobre la imagen correspondiente.

## 9. Revisar fallos comunes

| Síntoma | Qué revisar |
| --- | --- |
| Docker no se conecta al daemon | Confirma que el motor Linux esté corriendo con `docker version`. Se puede consultar la ejecución E2E archivada aunque el entorno local esté apagado. |
| `ImagePullBackOff` en demo | Comprueba el digest en GHCR, el nombre `ghcr-pull`, su namespace y el permiso de lectura. |
| Argo CD muestra `ComparisonError` | Comprueba la URL exacta del repo, la rama y `kubectl -n argocd describe application saludos-api`. Revisa la etiqueta del secreto de repositorio. |
| Argo CD queda en `Progressing` | Revisa `kubectl -n saludos-demo get pods` y `kubectl -n saludos-demo describe deployment saludos-api`. Las sondas y eventos indican si el problema está en la imagen o en el arranque. |
| El workflow no se inicia | Confirma el push a `main`, la ruta `.github/workflows/ci-cd.yml` y que Actions esté habilitado. Un cambio exclusivo de `values-release.yaml` está excluido del disparador. |
| El puerto 8080 está ocupado | Cambia el puerto local en el mapeo de Docker o en `port-forward` y actualiza la URL del cliente. |

## 10. Entregables y evaluación

El ZIP contiene el código, la documentación, el índice visual, los extractos de los registros y la grabación `VideoExplicacionUniSabana.mp4`. Abre primero el [índice de evidencia](evidencia/README.md). La matriz vincula cada punto de la actividad con el archivo de implementación, la imagen y el resultado observado.

- [Documentación de sincronización automática de Argo CD](https://argo-cd.readthedocs.io/en/stable/user-guide/auto_sync/)
- [Documentación de publicación de imágenes Docker en GitHub Actions](https://docs.github.com/en/actions/tutorials/publish-packages/publish-docker-images)
