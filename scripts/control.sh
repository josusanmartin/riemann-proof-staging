#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$WORK"
read -ra primitives < "$STAGE/board/boat/compact/required-targets.txt"
targets=(riemannHypothesis candidate_strict_improvement candidate_critical_line_bound candidate_critical_line_bound_cumulative)
for target in "${targets[@]}"; do echo "theorem $target : True := True.intro"; done > Good.lean
sed 's/candidate_strict_improvement : True := True.intro/candidate_strict_improvement : 1 = 1 := rfl/' Good.lean > Wrong.lean
sed 's/candidate_critical_line_bound : True := True.intro/candidate_critical_line_bound : True := by sorry/' Good.lean > Unproved.lean
for mod in Good Wrong Unproved; do
  lean -o "$mod.olean" "$mod.lean"
  LEAN_PATH="$WORK:$CLEAN" leanexport "$mod" -- "${primitives[@]}" "${targets[@]}" > "$mod.ndjson"
  zstd -q "$mod.ndjson" -o "$mod.ndjson.zst"
done
"$STAGE/scripts/check.sh" Good.ndjson Good.ndjson.zst
for invalid in Wrong Unproved; do
  if "$STAGE/scripts/check.sh" Good.ndjson "$invalid.ndjson.zst"; then exit 1; fi
done
echo "Positive and both negative controls passed."
