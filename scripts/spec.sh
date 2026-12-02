#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/env.sh"
ln -sfn "$STAGE/runtime/deps/zeta/ChallengeDeps.olean" "$WORK/spec/ChallengeDeps.olean"
(cd "$WORK/spec" && LEAN_PATH="$CLEAN" lean -o ChallengeDeps/CandidateSpec.olean ChallengeDeps/CandidateSpec.lean)
