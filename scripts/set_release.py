"""Genera el override de imagen del entorno demo."""
import json
import re
import sys
from pathlib import Path


def main(repository, digest):
    if not re.fullmatch(r"ghcr\.io/[a-z0-9][a-z0-9._-]*/[a-z0-9][a-z0-9._/-]*", repository):
        raise ValueError("Repositorio GHCR inválido")
    if not re.fullmatch(r"sha256:[0-9a-f]{64}", digest):
        raise ValueError("Digest OCI inválido")

    # Un archivo exclusivo para la imagen conserva las réplicas y el saludo del entorno.
    path = Path(__file__).resolve().parents[1] / "chart" / "values-release.yaml"
    image = {"image": {"repository": repository, "digest": digest}}
    path.write_text(json.dumps(image, indent=2) + "\n", encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main(*sys.argv[1:])
