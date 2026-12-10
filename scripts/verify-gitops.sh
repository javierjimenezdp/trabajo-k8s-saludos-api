#!/usr/bin/env bash
set -euo pipefail

repo="$GITHUB_SERVER_URL/$GITHUB_REPOSITORY.git"
kubectl create namespace argocd
kubectl create namespace saludos-demo

kubectl -n argocd create secret generic saludos-repo \
  --from-literal=type=git --from-literal=url="$repo" \
  --from-literal=username=x-access-token --from-literal=password="$LAB_TOKEN"
kubectl -n argocd label secret saludos-repo argocd.argoproj.io/secret-type=repository
kubectl -n saludos-demo create secret docker-registry ghcr-pull \
  --docker-server=ghcr.io --docker-username="$GITHUB_ACTOR" --docker-password="$LAB_TOKEN"

pwsh -NoProfile -File scripts/bootstrap.ps1 -RepoUrl "$repo"
for attempt in {1..72}; do
  snapshot=$(kubectl -n argocd get application saludos-api \
    -o jsonpath='{.status.sync.status}{" "}{.status.health.status}{" "}{.status.sync.revision}')
  if [[ "$snapshot" == "Synced Healthy $EXPECTED_REVISION" ]]; then
    echo "Argo CD: $snapshot"
    break
  fi
  if (( attempt == 72 )); then
    echo "::error::Argo CD no alcanzó Synced y Healthy en la revisión esperada ($snapshot)"
    exit 1
  fi
  sleep 5
done

kubectl -n saludos-demo rollout status deployment/saludos-api --timeout=60s
kubectl -n saludos-demo get deployment,services,pods
kubectl -n saludos-demo get deployment saludos-api -o json |
  jq -e --arg image "$EXPECTED_IMAGE" \
    '.status.readyReplicas == 2 and .spec.template.spec.containers[0].image == $image'
config=$(kubectl -n saludos-demo get deployment saludos-api -o json |
  jq -ce '.spec.template.spec.containers[0].env | map({key: .name, value: .value}) | from_entries')

kubectl -n saludos-demo port-forward service/saludos-api 18080:80 &
forward_pid=$!
trap 'kill "$forward_pid" 2>/dev/null || true' EXIT
curl --fail --silent --show-error --retry 12 --retry-connrefused --retry-delay 1 \
  http://127.0.0.1:18080/readyz | tee /tmp/saludos-ready.json | jq -e '.estado == "listo"'
curl --fail --silent --show-error http://127.0.0.1:18080/ |
  tee /tmp/saludos-demo.json | jq -e --arg version "$GITHUB_SHA" --argjson config "$config" \
    '.servicio == "saludos-api" and .entorno == $config.ENTORNO and
     .mensaje == $config.SALUDO and .version == $version'

{
  echo '### Verificación en Kubernetes'
  echo "- Argo CD: `$snapshot`"
  echo "- Imagen: `$EXPECTED_IMAGE`"
  echo '- Réplicas listas: 2 de 2'
  echo "- API: `$(jq -c . /tmp/saludos-demo.json)`"
  echo "- Readiness: `$(jq -c . /tmp/saludos-ready.json)`"
} >> "$GITHUB_STEP_SUMMARY"
