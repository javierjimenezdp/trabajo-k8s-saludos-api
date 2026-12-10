import json
import threading
import unittest
from http.server import ThreadingHTTPServer
from unittest.mock import patch
from urllib.error import HTTPError
from urllib.request import urlopen

from app import Handler


class ApiTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        cls.thread = threading.Thread(target=cls.server.serve_forever, daemon=True)
        cls.thread.start()
        cls.base_url = f"http://127.0.0.1:{cls.server.server_port}"

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.server.server_close()
        cls.thread.join()

    def get(self, path):
        return urlopen(self.base_url + path, timeout=5)

    def test_saludo_configurable(self):
        with patch.dict("os.environ", {
            "SALUDO": "¡Hola desde pruebas!", "ENTORNO": "test", "APP_VERSION": "abc123",
        }):
            with self.get("/?demo=1") as result:
                self.assertEqual(result.headers.get_content_type(), "application/json")
                self.assertEqual(json.load(result), {
                    "servicio": "saludos-api",
                    "mensaje": "¡Hola desde pruebas!",
                    "entorno": "test",
                    "version": "abc123",
                })

    def test_sondas(self):
        for path, status in (("/healthz", "vivo"), ("/readyz", "listo")):
            with self.subTest(path=path), self.get(path) as result:
                self.assertEqual(result.status, 200)
                self.assertEqual(json.load(result), {"estado": status})

    def test_ruta_inexistente(self):
        with self.assertRaises(HTTPError) as captured:
            self.get("/desconocida")
        with captured.exception as result:
            self.assertEqual(result.code, 404)
            self.assertIn("error", json.load(result))
