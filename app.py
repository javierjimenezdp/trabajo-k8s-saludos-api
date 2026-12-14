import json
import os
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit


def response(path):
    # Cada réplica obtiene su configuración del entorno y sirve respuestas sin estado compartido.
    if path == "/":
        return 200, {
            "servicio": "saludos-api",
            "mensaje": os.getenv("SALUDO", "Hola desde Kubernetes"),
            "entorno": os.getenv("ENTORNO", "local"),
            "version": os.getenv("APP_VERSION", "dev"),
        }
    if path == "/healthz":
        # La sonda de vida confirma que el proceso HTTP sigue atendiendo peticiones.
        return 200, {"estado": "vivo"}
    if path == "/readyz":
        # La API puede atender tráfico en cuanto responde por HTTP, pues carece de dependencias externas.
        return 200, {"estado": "listo"}
    return 404, {"error": "Ruta no encontrada"}


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        # La consulta de la URL no forma parte de la ruta utilizada por el servicio.
        status, payload = response(urlsplit(self.path).path)
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


if __name__ == "__main__":
    with ThreadingHTTPServer(("0.0.0.0", 8080), Handler) as server:
        server.serve_forever()
