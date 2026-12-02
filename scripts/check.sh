#!/usr/bin/env bash
# A disposable Linux container gets only the pinned checker, toolchain and inputs.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
reference=$(realpath "${1:?board reference}")
certificate=$(realpath "${2:?compressed solution export}")
support=$(mktemp -d)
scratch=$(mktemp -d)
image="riemann-referee-$(basename "$support" | tr '[:upper:]' '[:lower:]')"
container="referee-$(basename "$support" | tr '[:upper:]' '[:lower:]')"
cleanup() {
  docker rm -f "$container" >/dev/null 2>&1 || true
  docker image rm "$image" >/dev/null 2>&1 || true
  sudo rm -rf -- "$scratch" "$support"
}
trap cleanup EXIT
chmod 755 "$support"
mkdir -p "$support"/{usr,dev,proc,etc,tmp,input,checker}
for name in bin sbin lib lib64; do
  if [[ -L /$name ]]; then ln -s "$(readlink "/$name")" "$support/$name"; fi
done
tar -C "$support" -cf - . | docker import - "$image" >/dev/null
# Downloads are read-only to the referee even if the producer used mode 0600.
chmod a+r "$reference" "$certificate"
chmod -R a+rX "$root/lean" "$root/runtime/checker"
sudo chown 65534:65534 "$scratch"
timeout --kill-after=10s 5h docker run --rm --name "$container" \
  --network none --read-only --cap-drop ALL --security-opt no-new-privileges \
  --user 65534:65534 --memory=13g --memory-swap=13g --pids-limit=256 \
  --ulimit fsize=8589934592:8589934592 --ulimit stack=-1:-1 \
  -v /usr:/usr:ro -v "$root/board/boat/compact:/checker/scripts:ro" \
  -v "$root/lean:/checker/lean:ro" -v "$root/runtime/checker:/checker/bin:ro" \
  -v "$reference:/input/ref:ro" -v "$certificate:/input/solution.zst:ro" \
  -v "$scratch:/tmp" --workdir /tmp \
  -e PATH=/checker/lean/bin:/usr/bin:/bin -e HOME=/tmp "$image" /bin/bash -ec '
    echo "Expanding the certificate"
    zstd -qdc --memory=256MB /input/solution.zst > solution.ndjson
    echo "Starting the pinned matcher and both kernels"
    /bin/bash /checker/scripts/check-export.sh /input/ref /tmp/solution.ndjson /checker/bin/matchrunner > checker.log 2>&1 || {
      if [[ "$1" == control ]]; then tail -c 3000 checker.log; fi
      exit 1
    }
    echo "Both kernels passed"' checker "${3:-replay}"
