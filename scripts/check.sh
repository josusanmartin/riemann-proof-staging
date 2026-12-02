#!/usr/bin/env bash
# Host reads only pinned code and opaque bytes. Parse the export in a disposable jail.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
reference=$(realpath "${1:?board reference}")
certificate=$(realpath "${2:?compressed solution export}")
scratch=$(mktemp -d)
trap 'sudo rm -rf -- "$scratch"' EXIT
sudo chown nobody:nogroup "$scratch"
# Avoid runner credentials, repository mounts, network access and workflow commands in output.
sudo systemd-run --quiet --wait --pipe --collect -p MemoryMax=13G -p MemorySwapMax=0 \
  -p TasksMax=256 -p RuntimeMaxSec=18000 -p LimitFSIZE=8589934592 \
  /usr/bin/bwrap --unshare-all --die-with-parent --new-session --clearenv \
  --ro-bind /usr /usr --symlink usr/bin /bin --symlink usr/lib /lib --symlink usr/lib64 /lib64 \
  --proc /proc --dev /dev --dir /checker --dir /input \
  --ro-bind "$root/board/boat/compact" /checker/scripts --ro-bind "$root/lean" /checker/lean \
  --ro-bind "$root/runtime/checker" /checker/bin --ro-bind "$reference" /input/ref \
  --ro-bind "$certificate" /input/solution.zst --bind "$scratch" /tmp --chdir /tmp \
  --setenv PATH /checker/lean/bin:/usr/bin:/bin --setenv HOME /tmp --uid 65534 --gid 65534 --cap-drop ALL \
  /bin/bash -ec 'zstd -qdc --memory=256MB /input/solution.zst > solution.ndjson
    bash /checker/scripts/check-export.sh /input/ref /tmp/solution.ndjson /checker/bin/matchrunner > checker.log 2>&1'
