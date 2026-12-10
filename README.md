# Trabajo K8S · Saludos API

Saludos API es un microservicio HTTP que devuelve un saludo configurable y la versión de la imagen en ejecución. El servicio carece de estado compartido, por lo que Kubernetes puede ejecutar réplicas intercambiables. El chart reutiliza los mismos manifiestos para el laboratorio local y el entorno de demostración.

| Ruta | Respuesta |
| --- | --- |
| `GET /` | Saludo, entorno, servicio y versión |
| `GET /healthz` | Liveness |
| `GET /readyz` | Readiness |
| Cualquier otra ruta | HTTP 404 con cuerpo JSON |

## Arquitectura y archivos

```mermaid
flowchart LR
  A[Push a main] --> B[GitHub Actions]
  B --> C[GHCR · imagen por digest]
  B --> D[Git · values-release.yaml]
  D --> E[Argo CD · Helm]
  E --> F[Kubernetes · Deployment y Service]
  C --> F
  G[Cliente HTTP] --> F
```

- `app.py`, `tests/` y `Dockerfile` contienen la API, las pruebas y la definición de su imagen. El contenedor se ejecuta con UID 10001.
- `chart/` define un Deployment con sondas, recursos y actualización gradual, además de un Service ClusterIP. Los valores base usan una réplica. `values-demo.yaml` configura dos réplicas y el saludo de demostración. `values-release.yaml` fija el digest de la imagen elegida por CI.
- `gitops/application.yaml` define la aplicación de Argo CD. La sincronización automática corrige diferencias frente a Git y elimina recursos retirados de los manifiestos.
- `.github/workflows/ci-cd.yml` y `scripts/` automatizan validación, publicación y comprobación de la entrega.

El servicio se construye y versiona de forma independiente. Para aumentar capacidad se puede modificar `replicaCount` sin cambiar la API. La configuración por entorno vive en Helm y el digest permite identificar exactamente la imagen desplegada.

## Ejecutar la API y validar Helm

Desde la raíz del código, con Python 3.11 o posterior, Docker en modo Linux y Helm 3.

```powershell
python -m unittest discover -s tests -v
docker build -t saludos-api:dev .
docker run --rm --read-only -p 127.0.0.1:8080:8080 -e ENTORNO=local saludos-api:dev
```

En otra terminal.

```powershell
Invoke-RestMethod http://localhost:8080/
Invoke-RestMethod http://localhost:8080/healthz
Invoke-RestMethod http://localhost:8080/readyz
helm lint chart --strict
helm template saludos-api chart
helm template saludos-api chart -f chart/values-demo.yaml -f chart/values-release.yaml
```

Para un despliegue local con kind, detén el contenedor anterior con Ctrl+C y ejecuta lo siguiente. Helm instala un release local en un namespace dedicado.

```powershell
kind create cluster --name saludos-local
kind load docker-image saludos-api:dev --name saludos-local
helm upgrade --install saludos-api chart -n saludos-local --create-namespace --wait
kubectl -n saludos-local get deploy,svc,pods
kubectl -n saludos-local port-forward svc/saludos-api 8080:80
```

## Ejecutar CI/CD en GitHub

El workflow se instala en la raíz de un repositorio GitHub. Un pull request a `main` ejecuta pruebas HTTP, Helm y una prueba de la imagen. Un push a `main` publica en GHCR y escribe el digest en Git mediante un commit de la cuenta de automatización. Ese commit usa `GITHUB_TOKEN`, por lo que no vuelve a disparar el pipeline. La rama de este laboratorio debe permitir el push de dicho token. Si se cambia la rama, actualiza los filtros, la guarda, el destino del push y el parámetro `Branch` del instalador.

Tras la publicación, el workflow crea un clúster kind temporal, instala Argo CD y conecta el repositorio Git y el registro privado con credenciales efímeras. Comprueba la revisión Git exacta, el digest de la imagen, las dos réplicas y el JSON servido por la API. El resumen del run registra estas comprobaciones.

## Conectar un clúster propio

Selecciona el contexto de Kubernetes donde se instalará Argo CD y espera la primera publicación en GHCR. Usa dos credenciales con lectura, una para Git y otra con `read:packages` si el registro es privado. Define `GIT_TOKEN`, `GHCR_TOKEN` y `GH_USER` como variables de entorno de esa terminal. No se guardan en Git.

```powershell
kubectl config current-context
$repo = 'https://github.com/USUARIO/REPOSITORIO.git'
kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -
kubectl create namespace saludos-demo --dry-run=client -o yaml | kubectl apply -f -
kubectl -n argocd create secret generic saludos-repo --from-literal=type=git --from-literal="url=$repo" --from-literal="username=$env:GH_USER" --from-literal="password=$env:GIT_TOKEN"
kubectl -n argocd label secret saludos-repo argocd.argoproj.io/secret-type=repository
kubectl -n saludos-demo create secret docker-registry ghcr-pull --docker-server=ghcr.io --docker-username="$env:GH_USER" --docker-password="$env:GHCR_TOKEN"
.\scripts\bootstrap.ps1 -RepoUrl $repo -Branch main
kubectl -n argocd get application saludos-api -w
```

Cuando la aplicación esté `Synced` y `Healthy`, verifica el Deployment y abre el puerto local. En otra terminal, consulta la API con `Invoke-RestMethod http://localhost:8080/`.

```powershell
kubectl -n saludos-demo rollout status deploy/saludos-api
kubectl -n saludos-demo get deploy,svc,pods
kubectl -n saludos-demo port-forward svc/saludos-api 8080:80
```

Para comprobar un nuevo despliegue, haz un cambio en `app.py`, súbelo a `main` y compara el campo `version` de la API con el SHA del commit de código. En un clúster persistente, Argo CD puede tardar unos minutos en detectar el commit de configuración. Para regresar a una imagen anterior, restaura su digest en Git y deja que Argo CD sincronice la revisión. Si el commit de recuperación cambia solo `chart/values-release.yaml`, el filtro de GitHub Actions conserva el digest elegido.

## Rúbrica

| Criterio visible | Evidencia en el proyecto |
| --- | --- |
| Microservicio, Docker, Helm, Kubernetes y Argo CD | API JSON, Dockerfile, chart, Application de Argo CD y comprobaciones de Kubernetes |
| Pipelines, automatización y entregables | Workflow de CI/CD, publicación por SHA y digest, commit GitOps, código fuente y video |
| Documentación, estructura y presentación | Guía de ejecución, diagrama, organización por responsabilidad y presentación en español |

## Referencias

- [Argo CD · Sincronización automática](https://argo-cd.readthedocs.io/en/stable/user-guide/auto_sync/)
- [GitHub Actions · Publicar imágenes de Docker](https://docs.github.com/en/actions/tutorials/publish-packages/publish-docker-images)
