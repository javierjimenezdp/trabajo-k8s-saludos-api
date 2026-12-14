#!/usr/bin/env bash
set -euo pipefail

image=$1
expected_version=$2
# Docker asigna un puerto libre en el runner para evitar colisiones de pruebas.
container=$(docker run -d --read-only -p 127.0.0.1::8080 \
  -e ENTORNO=ci -e 'SALUDO=Hola desde CI' "$image")
cleanup() {
  if (( $? != 0 )); then docker logs "$container" >&2; fi
  docker rm -f "$container" >/dev/null
}
trap cleanup EXIT
port=$(docker port "$container" 8080/tcp)

# El socket puede estar publicado antes de que Python acepte conexiones HTTP.
curl --fail --silent --show-error --retry 15 --retry-all-errors --retry-delay 1 \
  "http://$port/readyz" | jq -e '.estado == "listo"'
curl --fail --silent --show-error "http://$port/healthz" | jq -e '.estado == "vivo"'
curl --fail --silent --show-error "http://$port/" | jq -e --arg version "$expected_version" \
  '.entorno == "ci" and .mensaje == "Hola desde CI" and .version == $version'
test "$(docker exec "$container" id -u)" = 10001
