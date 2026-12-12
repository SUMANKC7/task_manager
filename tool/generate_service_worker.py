"""Generate the localhost demo worker from Flutter's precache manifest."""

import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
from urllib.parse import quote


def generate(build: Path) -> str:
    data = json.loads((build / "precache_manifest.json").read_bytes())
    if data.get("version") != 1:
        raise ValueError("Unsupported Flutter precache manifest version.")

    entries = {}
    for entry in data["entries"]:
        path = PurePosixPath(entry["url"])
        if path.is_absolute() or ".." in path.parts or not path.parts:
            raise ValueError(f"Invalid precache path {entry['url']!r}.")
        if str(path) in {"taskroom_sw.js", "taskroom_sw.js.tmp"}:
            continue
        if not build.joinpath(*path.parts).is_file():
            raise ValueError(f"Missing precache file {entry['url']!r}.")
        entries[str(path)] = entry

    if not {"index.html", "flutter_bootstrap.js"} <= entries.keys():
        raise ValueError("The manifest is missing the app shell.")
    if "canvaskit/canvaskit.wasm" not in entries:
        raise ValueError("Rebuild with --no-web-resources-cdn to bundle CanvasKit.")

    template = Path(__file__).with_name("service_worker.js").read_bytes()
    manifest = json.dumps(entries, sort_keys=True).encode("utf-8")
    version = hashlib.sha256(manifest + template).hexdigest()[:20]
    assets = json.dumps([quote(path, safe="/") for path in sorted(entries)])
    worker = template.decode().replace("{{VERSION}}", version).replace("{{ASSETS}}", assets)
    output = build / "taskroom_sw.js"
    temporary = output.with_suffix(".js.tmp")
    temporary.write_text(worker, encoding="utf-8")
    temporary.replace(output)
    return version


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("build", type=Path)
    arguments = parser.parse_args()
    print(f"Generated Taskroom service worker {generate(arguments.build)}.")
