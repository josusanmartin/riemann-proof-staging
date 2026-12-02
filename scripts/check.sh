#!/usr/bin/env bash
# Trusted host mounts only the checker, runtime and two input files into the jail.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
reference=$(realpath "${1:?board reference}")
certificate=$(realpath "${2:?compressed solution export}")
jail=$(mktemp -d)
scratch=$(mktemp -d)
trap 'sudo rm -rf -- "$scratch" "$jail"' EXIT
chmod 755 "$jail"
mkdir -p "$jail"/{usr,dev,proc,etc,tmp,input,checker}
for name in bin sbin lib lib64; do
  if [[ -L /$name ]]; then ln -s "$(readlink "/$name")" "$jail/$name"; fi
done
sudo chown nobody:nogroup "$scratch"
# PID 1 sets up mounts before dropping to the checker UID. No runner home or
# repository is mounted. Do not expose checker output containing submitted names.
sudo systemd-run --quiet --wait --pipe --collect --service-type=exec \
  -p "RootDirectory=$jail" -p User=nobody -p Group=nogroup \
  -p "BindReadOnlyPaths=/usr $root/board/boat/compact:/checker/scripts $root/lean:/checker/lean $root/runtime/checker:/checker/bin $reference:/input/ref $certificate:/input/solution.zst" \
  -p "BindPaths=$scratch:/tmp" -p ReadWritePaths=/tmp -p WorkingDirectory=/tmp \
  -p PrivateNetwork=yes -p PrivateDevices=yes -p NoNewPrivileges=yes -p ProtectSystem=strict \
  -p CapabilityBoundingSet= -p ProtectControlGroups=yes -p ProtectKernelTunables=yes \
  -p 'SystemCallFilter=~@network-io' -p SystemCallArchitectures=native -p KillMode=control-group \
  -p MemoryMax=13G -p MemorySwapMax=0 -p TasksMax=256 -p RuntimeMaxSec=18000 \
  -p LimitFSIZE=8589934592 -p LimitSTACK=infinity \
  /usr/bin/env -i PATH=/checker/lean/bin:/usr/bin:/bin HOME=/tmp /bin/bash -ec '
    echo "Expanding the certificate"
    zstd -qdc --memory=256MB /input/solution.zst > solution.ndjson
    echo "Starting the pinned matcher and both kernels"
    bash /checker/scripts/check-export.sh /input/ref /tmp/solution.ndjson /checker/bin/matchrunner > checker.log 2>&1
    echo "Both kernels passed"'
