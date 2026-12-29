"""The installable app: every file it names must really be served."""

import re
from pathlib import Path

FRONTEND = Path(__file__).resolve().parent.parent / "frontend"


def test_manifest_and_its_icons(client):
    manifest = client.get("/manifest.json").json()
    assert manifest["name"] == "Luna Pet Care & Games"
    assert manifest["display"] == "standalone"
    for icon in manifest["icons"]:
        assert client.get(icon["src"]).status_code == 200, icon["src"]


def test_service_worker_saves_only_files_that_exist(client):
    source = client.get("/service-worker.js").text
    files = re.findall(r'"(/[^"]*\.[a-z0-9]+)"', source)
    for names, folder, extension in re.findall(r"\[([^\[\]]*)\]\.map\(\(name\) => `/(.+?)/\$\{name\}\.(\w+)`\)", source):
        files += [f"/{folder}/{name}.{extension}" for name in re.findall(r'"([^"]+)"', names)]
    files = [file for file in files if file != "/service-worker.js"]

    assert len(files) > 50
    assert [file for file in files if not (FRONTEND / file.lstrip("/")).is_file()] == []
