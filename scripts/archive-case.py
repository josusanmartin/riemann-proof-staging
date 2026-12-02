"""Operator regression fixtures only. Participant intake always uses the frozen staging incumbent."""
import json
from pathlib import Path
import shutil
import sys
from prepare import prepare

record_id, destination = sys.argv[1:]
if record_id not in {"critical-line-669-800", "devine-simple-zeros-opening"}:
    raise SystemExit("Unknown archived control")
board = Path(__file__).resolve().parents[1] / "board"
record_dir = board / "submissions" / record_id
receipt = json.loads((record_dir / "verification/attestation.json").read_text())
records = json.loads((board / "data/records.json").read_text())
record = next(r for r in records if r["id"] == record_id)
assert record["exactRational"] == receipt["score"] and record["status"] == receipt["result"] == "kernel-verified"
incumbent_id = receipt["previousRecordId"]
if incumbent_id == "simple-zeros:opening":
    assert record["track"] == "simple-zeros"
    before = {"id": incumbent_id, "exactRational": {"numerator":"2","denominator":"3"}, "exactExpression": "(2 : ℝ) / 3"}
else:
    before = next(r for r in records if r["id"] == incumbent_id and r["track"] == record["track"])
score = receipt["score"]
prepare(record["track"], score["numerator"], score["denominator"], destination, before)
shutil.copyfile(record_dir / "proof/Solution.lean", Path(destination) / "Solution/Candidate.lean")
