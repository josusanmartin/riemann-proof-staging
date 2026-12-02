#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$WORK"
read -ra primitives < "$STAGE/board/boat/compact/required-targets.txt"
targets=(riemannHypothesis candidate_strict_improvement candidate_critical_line_bound candidate_critical_line_bound_cumulative)
lean -j2 --tstack=400000 -o Solution/Candidate.olean Solution/Candidate.lean
printf 'import Main\nimport Solution.Candidate\n' > Bundle.lean
export LEAN_PATH="$STAGE/runtime/foundation:$WORK:$WORK/spec:$BASE${PROJECT_LEAN_PATH:+:$PROJECT_LEAN_PATH}"
lean -o Bundle.olean Bundle.lean
leanexport Bundle -- "${primitives[@]}" "${targets[@]}" | zstd -T2 -3 -o solution.ndjson.zst
sha256sum solution.ndjson.zst
