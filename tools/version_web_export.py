#!/usr/bin/env python3
"""Stamp Godot's Web export without changing project/save names or page URL."""
from hashlib import sha256
from pathlib import Path
import json, re, shutil, sys
project = Path(__file__).resolve().parent.parent
version = re.search(r'^const GAME_VERSION\s*=\s*"([0-9.]+)"', (project / 'Park.gd').read_text(), re.M)[1]
if f'VERSION="V{version}"' not in (project / 'ParkTitle.gd').read_text():
    raise RuntimeError("Title and park versions disagree")
root = Path(sys.argv[1])
html = root / "index.html"
pck = root / "index.pck"
digest = sha256(pck.read_bytes()).hexdigest()
stem = "pond-" + digest[:12]
source = html.read_text()
match = re.search(r"const GODOT_CONFIG = (\{[^\n]+\});", source)
if not match:
    raise RuntimeError("unrecognised Godot Web config")
config = json.loads(match[1])
if config["executable"] != "index":
    raise RuntimeError("unexpected export stem")
config["executable"] = stem
config["fileSizes"] = {key.replace("index.", stem + ".", 1): value for key, value in config["fileSizes"].items()}
source = source[:match.start(1)] + json.dumps(config, separators=(",", ":")) + source[match.end(1):]
for path in root.glob("index.*"):
    if path == html:
        continue
    target = root / (stem + path.name[5:])
    shutil.copyfile(path, target)
    source = source.replace('"' + path.name + '"', '"' + target.name + '"')
source = source.replace("</head>", f'<meta name="pond-build" content="{digest}">\n</head>')
html.write_text(source)
for ext in ("js", "wasm", "pck"):
    assert (root / f"{stem}.{ext}").stat().st_size == (root / f"index.{ext}").stat().st_size
(root / "version.json").write_text(json.dumps({"phase": "33", "version": version, "pck_sha256": digest, "asset_stem": stem, "bytes": pck.stat().st_size}, indent=2) + "\n")
print(stem, digest, pck.stat().st_size)
