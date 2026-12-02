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
# Exercise the exact participant export helper with a tiny fixture foundation.
fixture="$WORK/fixture"
mkdir -p "$fixture"/{scripts,runtime/foundation,project/Solution,project/spec}
cp "$STAGE"/scripts/{env,export}.sh "$fixture/scripts/"
ln -s "$STAGE/lean" "$fixture/lean"
ln -s "$STAGE/board" "$fixture/board"
ln -s "$STAGE/runtime/deps" "$fixture/runtime/deps"
ln -s "$STAGE/runtime/compat" "$fixture/runtime/compat"
echo 'import Init' > "$fixture/runtime/foundation/Main.lean"
(cd "$fixture/runtime/foundation" && lean -o Main.olean Main.lean)
cp Good.lean "$fixture/project/Solution/Candidate.lean"
WORK="$fixture/project" "$fixture/scripts/export.sh"
"$STAGE/scripts/check.sh" Good.ndjson "$fixture/project/solution.ndjson.zst" control
for invalid in Wrong Unproved; do
  if "$STAGE/scripts/check.sh" Good.ndjson "$invalid.ndjson.zst" control; then exit 1; fi
done
echo "Positive and both negative controls passed."
