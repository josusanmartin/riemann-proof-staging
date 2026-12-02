# Source with WORK set to the absolute workspace created by scripts/prepare.py.
STAGE=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$(realpath "${WORK:?set WORK to the prepared workspace}")
export PATH="$STAGE/lean/bin:$PATH"
BASE="$STAGE/runtime/compat:$(find "$STAGE/runtime/deps" -mindepth 1 -maxdepth 1 -type d | sort | paste -sd:):$STAGE/lean/lib/lean"
CLEAN="$WORK/spec:$STAGE/runtime/interface:$BASE"
export LEAN_PATH="$CLEAN${PROJECT_LEAN_PATH:+:$PROJECT_LEAN_PATH}"
