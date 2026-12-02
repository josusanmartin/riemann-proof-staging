"""Fetch only a public GitHub release asset selected by a maintainer, with a mandatory hash."""
import hashlib
import os
from pathlib import Path
import re
import urllib.request

url = os.environ["ASSET_URL"]
if not re.fullmatch(r"https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+/releases/download/[A-Za-z0-9_.-]+/[A-Za-z0-9_-]+\.ndjson\.zst", url):
    raise SystemExit("Use a public GitHub release asset URL ending in .ndjson.zst")
if not re.fullmatch(r"[a-f0-9]{64}", os.environ["ASSET_SHA"]):
    raise SystemExit("Invalid SHA-256")
digest = hashlib.sha256()
size = 0
target = Path(os.environ["WORK"]) / "submitted.ndjson.zst"
with urllib.request.urlopen(url, timeout=120) as response, target.open("xb") as dst:
    while chunk := response.read(1024 * 1024):
        size += len(chunk)
        if size >= 2**31:
            raise SystemExit("Compressed asset exceeds pilot capacity")
        digest.update(chunk)
        dst.write(chunk)
if digest.hexdigest() != os.environ["ASSET_SHA"]:
    raise SystemExit("Export digest mismatch")
print("Downloaded verified compressed bytes:", size, digest.hexdigest())
