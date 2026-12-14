# Evidencia visual E2E · Trabajo K8S

**UNISABANA / Arquitectura de Software EFIN 2026-6 / JAVJIMEN**

La secuencia documenta desde el commit de código hasta la petición HTTP a la API desplegada. Los pantallazos se tomaron en la interfaz de GitHub Actions y sus registros. Los paneles explicativos del run inicial conservan un extracto de texto asociado y las comprobaciones locales de Helm.

## Pantallazos directos del 13 de diciembre

| Pantallazo | Qué muestra | Registro original |
| --- | --- | --- |
| [01 · GitHub Actions](pantallazos/01-github-actions.png) | Push a `main`, commit de código y estado de los tres jobs. | [Resumen del run](https://github.com/javierjimenezdp/trabajo-k8s-saludos-api/actions/runs/49209719401) |
| [02 · Docker](pantallazos/02-docker.png) | Comando `docker build`, prueba de la imagen y ejecución de Docker en el runner. | [Job publicar](https://github.com/javierjimenezdp/trabajo-k8s-saludos-api/actions/runs/49209719401/job/151386412151) |
| [03 · Helm](pantallazos/03-helm.png) | Comandos `helm lint` con base y overrides, `helm template` y resultado de validación. | [Job validar](https://github.com/javierjimenezdp/trabajo-k8s-saludos-api/actions/runs/49209719401/job/151386334693) |
| [04 · Argo CD](pantallazos/04-argocd.png) | Creación de la Application y revisión reportada como `Synced Healthy`. | [Job verificar-gitops](https://github.com/javierjimenezdp/trabajo-k8s-saludos-api/actions/runs/49209719401/job/151386527899) |
| [05 · Kubernetes](pantallazos/05-kubernetes.png) | Rollout, Deployment `2/2`, Service ClusterIP y dos Pods `Running`. | [Job verificar-gitops](https://github.com/javierjimenezdp/trabajo-k8s-saludos-api/actions/runs/49209719401/job/151386527899) |
| [06 · Respuesta real de la API](pantallazos/06-api.png) | JSON recibido de la API y de `/readyz`, con entorno, saludo y SHA de la imagen. | [Resumen del run](https://github.com/javierjimenezdp/trabajo-k8s-saludos-api/actions/runs/49209719401) |

## Ejecución inicial del 10 de diciembre

El push a `main` activó las tres etapas. El registro devolvió el digest de la imagen, el bot actualizó Git, Argo CD reportó `Synced Healthy` para la revisión exacta, Kubernetes mostró **2/2** réplicas listas y los dos controles HTTP del job devolvieron `true`. [Resumen del run 48586422801](https://github.com/javierjimenezdp/trabajo-k8s-saludos-api/actions/runs/48586422801)

## Secuencia visual

| Paso | Qué comprobar en la imagen | Imagen y registro |
| --- | --- | --- |
| 01 · Commit y CI/CD | Evento `push` en `main`, SHA de entrada y tres jobs exitosos. | [Ver imagen](imagenes/01-commit-y-pipeline.png) · [Leer registro](registros/01-commit-y-pipeline.txt) |
| 02 · Microservicio funcional | Tres pruebas HTTP exitosas. El contrato incluye saludo configurable, salud, disponibilidad y error 404. | [Ver imagen](imagenes/02-api-funcional.png) · [Leer registro](registros/02-api-funcional.txt) |
| 03 · Docker | Construcción de la imagen, ejecución de su prueba y configuración del proceso, las variables, el UID y el puerto. | [Ver imagen](imagenes/03-docker.png) · [Leer registro](registros/03-docker.txt) |
| 04 · Helm y configuración | Dos validaciones de Helm, renderizado de Deployment y Service, una réplica en base y dos en demo. Los saludos, entornos e imágenes cambian según los valores. | [Ver imagen](imagenes/04-helm-valores.png) · [Leer registro](registros/04-helm-valores.txt) |
| 05 · Publicación y cambio en Git | Digest real en GHCR, commit automático y push exitoso a `main`. | [Ver imagen](imagenes/05-publicacion-y-commit-gitops.png) · [Leer registro](registros/05-publicacion-y-commit-gitops.txt) |
| 06 · Clúster y Argo CD | El plano de control de kind quedó listo. Se instalaron Argo CD, su controlador, el servidor de repositorios y el CRD Application. | [Ver imagen](imagenes/06-kubernetes-y-argocd.png) · [Leer registro](registros/06-kubernetes-y-argocd.txt) |
| 07 · Git y Application | Se preparó el acceso privado, se creó la Application y su definición declara URL, rama, carpeta del chart, overrides y destino. | [Ver imagen](imagenes/07-repositorio-y-application.png) · [Leer registro](registros/07-repositorio-y-application.txt) |
| 08 · Sincronización GitOps | El SHA esperado coincide con el SHA marcado `Synced Healthy`. | [Ver imagen](imagenes/08-argo-sincronizacion.png) · [Leer registro](registros/08-argo-sincronizacion.txt) |
| 09 · Deployment, Service y Pods | Rollout correcto, **2/2** réplicas listas, dos Pods `Running` y el Service ClusterIP en el puerto 80. | [Ver imagen](imagenes/09-deployment-service-y-pods.png) · [Leer registro](registros/09-deployment-service-y-pods.txt) |
| 10 · Prueba HTTP en Kubernetes | Reenvío al Service y dos aserciones HTTP exitosas. El job exigió respuesta de readiness, saludo demo y SHA del código. | [Ver imagen](imagenes/10-peticion-http-e2e.png) · [Leer registro](registros/10-peticion-http-e2e.txt) |
| 11 · Documentación y entrega | Estructura de archivos, comentarios de diseño, guía de ejecución, evidencia y video de presentación. | [Ver imagen](imagenes/11-documentacion-y-entregables.png) · [Leer detalle](registros/11-documentacion-y-entregables.txt) |

## Matriz del enunciado

| Requisito | Implementación | Evidencia |
| --- | --- | --- |
| Crear un microservicio básico e individualmente desplegable | [API](../app.py), [pruebas](../tests/test_http.py) y una imagen propia. | [02](imagenes/02-api-funcional.png), [09](imagenes/09-deployment-service-y-pods.png), [10](imagenes/10-peticion-http-e2e.png) |
| Contenerizarlo con Docker y su configuración | [Dockerfile](../Dockerfile), [contexto Docker](../.dockerignore) y [prueba de imagen](../scripts/smoke-image.sh). | [03](imagenes/03-docker.png) |
| Crear el chart Helm con valores y configuración | [Chart](../chart/Chart.yaml), [Deployment](../chart/templates/deployment.yaml) y [Service](../chart/templates/service.yaml). | [04](imagenes/04-helm-valores.png), [09](imagenes/09-deployment-service-y-pods.png) |
| Usar defaults y overrides por entorno | [Base](../chart/values.yaml), [demo](../chart/values-demo.yaml) y [release](../chart/values-release.yaml). | [04](imagenes/04-helm-valores.png), [05](imagenes/05-publicacion-y-commit-gitops.png) |
| Instalar Argo CD en Kubernetes | [Bootstrap](../scripts/bootstrap.ps1) y [prueba E2E](../scripts/verify-gitops.sh). | [06](imagenes/06-kubernetes-y-argocd.png) |
| Configurar el repositorio Git como origen | `repoURL` y `targetRevision` en la [Application](../gitops/application.yaml), con secreto de repositorio en el clúster. | [07](imagenes/07-repositorio-y-application.png), [08](imagenes/08-argo-sincronizacion.png) |
| Definir Application usando Helm | `source.path: chart`, `source.helm.valueFiles`, destino y sincronización automática en la [Application](../gitops/application.yaml). | [07](imagenes/07-repositorio-y-application.png), [08](imagenes/08-argo-sincronizacion.png), [09](imagenes/09-deployment-service-y-pods.png) |
| Detectar commits en una rama y automatizar construcción y despliegue | [Workflow de GitHub Actions](../.github/workflows/ci-cd.yml) para `main`, [actualización del digest](../scripts/set_release.py) y [verificación en Kubernetes](../scripts/verify-gitops.sh). | [01](imagenes/01-commit-y-pipeline.png), [03](imagenes/03-docker.png), [05](imagenes/05-publicacion-y-commit-gitops.png), [08](imagenes/08-argo-sincronizacion.png), [10](imagenes/10-peticion-http-e2e.png) |
| Entregar el código y presentar el resultado | [Guía](../README.md) y [video incluido](../VideoExplicacionUniSabana.mp4). | [11](imagenes/11-documentacion-y-entregables.png) |

## Matriz de evaluación

| Criterio de nivel Excelente | Evidencia directa |
| --- | --- |
| **Microservicio funcional, Docker, chart estructurado con valores personalizados, Kubernetes e integración con Argo CD** | [Pruebas HTTP](imagenes/02-api-funcional.png), [imagen Docker](imagenes/03-docker.png), [base y demo](imagenes/04-helm-valores.png), [instalación de Argo CD](imagenes/06-kubernetes-y-argocd.png), [aplicación sincronizada](imagenes/08-argo-sincronizacion.png) y [dos réplicas listas](imagenes/09-deployment-service-y-pods.png). |
| **Pipelines automatizados, detección de commits, despliegue exitoso, código estructurado y video del resultado** | [Disparador y trabajos](imagenes/01-commit-y-pipeline.png), [commit GitOps](imagenes/05-publicacion-y-commit-gitops.png), [solicitud E2E](imagenes/10-peticion-http-e2e.png), [estructura](imagenes/11-documentacion-y-entregables.png) y [video](../VideoExplicacionUniSabana.mp4). |
| **Documentación, claridad del código, comentarios, estructura de archivos y presentación del flujo** | [README de principio a fin](../README.md), [selección de imagen por digest](../chart/templates/_helpers.tpl), [validación de revisión exacta](../scripts/verify-gitops.sh), este índice, [estructura de archivos](imagenes/11-documentacion-y-entregables.png) y [video](../VideoExplicacionUniSabana.mp4). |

## Consultar las fuentes originales

- [Validación HTTP y Helm](https://github.com/javierjimenezdp/trabajo-k8s-saludos-api/actions/runs/48586422801/job/149294044818)
- [Construcción Docker, publicación y commit de configuración](https://github.com/javierjimenezdp/trabajo-k8s-saludos-api/actions/runs/48586422801/job/149294208331)
- [Kubernetes, Argo CD y comprobación de la API](https://github.com/javierjimenezdp/trabajo-k8s-saludos-api/actions/runs/48586422801/job/149294559346)
- [Commit de código](https://github.com/javierjimenezdp/trabajo-k8s-saludos-api/commit/9cee1b872de376736def51937c07f0cf2ce9f20f)
- [Commit de configuración](https://github.com/javierjimenezdp/trabajo-k8s-saludos-api/commit/c5c3ddbcae72c42108542a20af2e162b7ee66b75)

La [grabación final](../VideoExplicacionUniSabana.mp4) presenta el recorrido con los pantallazos del run. Los enlaces locales permiten revisar la entrega extraída, incluso sin iniciar sesión en el repositorio.
