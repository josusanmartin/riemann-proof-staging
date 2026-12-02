#!/usr/bin/env bash
# Compile the public archived participant source offline with no credentials or host write access.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
layout=$(mktemp -d)
image="exporter-$(basename "$layout" | tr '[:upper:]' '[:lower:]')"
name="$image-worker"
cleanup() {
  docker rm -f "$name" >/dev/null 2>&1 || true
  docker image rm "$image" >/dev/null 2>&1 || true
  rm -rf -- "$layout"
}
trap cleanup EXIT
mkdir -p "$layout"/{usr,dev,proc,etc,tmp,stage}
chmod 755 "$layout"
for n in bin sbin lib lib64; do if [[ -L /$n ]]; then ln -s "$(readlink /$n)" "$layout/$n"; fi; done
tar -C "$layout" -cf - . | docker import - "$image" >/dev/null
chmod -R a+rX "$root/lean" "$root/runtime"
# spec.sh made an absolute link in the host namespace. Recreate it in the guest.
ln -sfn /stage/runtime/deps/zeta/ChallengeDeps.olean "$WORK/spec/ChallengeDeps.olean"
docker run --rm --name "$name" --network none --read-only --user "$(id -u):$(id -g)" \
  --security-opt no-new-privileges --cap-drop ALL --memory=14g --memory-swap=14g --pids-limit=512 \
  --ulimit stack=-1:-1 --tmpfs /tmp:size=1g --workdir /stage \
  -v /usr:/usr:ro -v "$root/scripts:/stage/scripts:ro" -v "$root/board:/stage/board:ro" \
  -v "$root/lean:/stage/lean:ro" -v "$root/runtime:/stage/runtime:ro" -v "$WORK:/work" \
  -e WORK=/work -e HOME=/tmp -e LEAN_NUM_THREADS=2 "$image" /bin/bash /stage/scripts/export.sh
test -f "$WORK/solution.ndjson.zst" && test ! -L "$WORK/solution.ndjson.zst"
