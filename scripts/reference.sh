#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/env.sh"
cd "$WORK"
read -ra primitives < "$STAGE/board/boat/compact/required-targets.txt"
LEAN_PATH="$CLEAN" lean -o Reference.olean Reference.lean
LEAN_PATH="$WORK:$CLEAN" leanexport Reference -- "${primitives[@]}" riemannHypothesis candidate_strict_improvement candidate_critical_line_bound candidate_critical_line_bound_cumulative > reference.ndjson
