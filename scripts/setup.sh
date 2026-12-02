#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
revision=$(cat BOARD_REVISION)
[[ $(uname -ms) == 'Linux x86_64' ]]
if [[ ! -d board ]]; then
  git init -q board
  git -C board fetch -q --depth=1 https://github.com/josusanmartin/riemann.git "$revision"
  git -C board checkout -q --detach FETCH_HEAD
fi
[[ $(git -C board rev-parse HEAD) == "$revision" && -z $(git -C board status --porcelain) ]]
if [[ ! -d lean ]]; then bash board/boat/compact/install-toolchain.sh "$root/lean"; fi
if [[ ! -d runtime ]]; then bash board/boat/compact/install-runtime.sh "$root/runtime" "$root/board/challenge/compact-runtime.json"; fi
[[ $(lean/bin/lean --githash) == eb6cafb7290e8bd5f2937522d8d804f58f02bafc ]]
test -x lean/bin/leanexport && test -x runtime/checker/matchrunner
