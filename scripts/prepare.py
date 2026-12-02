"""Create the same CandidateSpec and reference signatures as the pinned board."""
import json
from fractions import Fraction
from pathlib import Path
import re
import sys

def prepare(track, numerator, denominator, destination, previous=None):
    templates = {"critical-line": "Challenge.Candidate.lean", "simple-zeros": "Simple.Candidate.lean"}
    if track not in templates or not all(re.fullmatch(r"[1-9][0-9]{0,199}", n) for n in (numerator, denominator)):
        raise SystemExit("Choose a supported track and two positive integer strings (up to 200 digits).")
    board = Path(__file__).resolve().parents[1] / "board"
    records = json.loads((board / "data/records.json").read_text())
    if previous is None:
        previous = next(r for r in reversed(records) if r["track"] == track and r["status"] == "kernel-verified")
    old = previous["exactRational"]
    if not Fraction(int(old["numerator"]), int(old["denominator"])) < Fraction(int(numerator), int(denominator)) <= 1:
        raise SystemExit("The claim must strictly improve the pinned record and be at most one.")
    work = Path(destination)
    work.mkdir(parents=True, exist_ok=False)
    (work / "spec/ChallengeDeps").mkdir(parents=True)
    (work / "Solution").mkdir()
    source = board / "challenge/templates"
    spec = (source / "CandidateSpec.lean.tmpl").read_text().replace("{{CURRENT_EXPRESSION}}", previous["exactExpression"])
    (work / "spec/ChallengeDeps/CandidateSpec.lean").write_text("import LegacyFinsetSyntax\n" + spec.replace("{{NUMERATOR}}", numerator).replace("{{DENOMINATOR}}", denominator))
    reference = (source / templates[track]).read_bytes()
    (work / "Reference.lean").write_bytes(reference)
    (work / "Solution/Candidate.lean").write_bytes(reference)
    print(f"Prepared {track} for {numerator}/{denominator} against {previous['id']}")


if __name__ == "__main__":
    prepare(*sys.argv[1:])
