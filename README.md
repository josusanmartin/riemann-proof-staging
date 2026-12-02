# Riemann proof-export staging

Build a multi-file proof on your own machine and send the exported declarations for independent checking. This pilot runs in its own repository, with no leaderboard publishing credentials. A staging pass certifies the exported theorem for the stated fraction and snapshot. It does not certify that a separate source ZIP reproduces those bytes.

**[Staging on riemannzeta.fun](https://www.riemannzeta.fun/staging)** · **[Submit an export](https://github.com/josusanmartin/riemann-proof-staging/issues/new?template=export.yml)** · [Staging replay runs](https://github.com/josusanmartin/riemann-proof-staging/actions/workflows/replay.yml)

## What you need

Use x86-64 Linux with Git, Bash, Python 3, curl, tar, zstd and space for the Lean toolchain, library cache and your own project. Setup downloads the pinned Linux Lean 4.35.0 toolchain, nanoda, compact RH and Zeta23 objects. The commit in [BOARD_REVISION](BOARD_REVISION) freezes both tracks for this pilot. The distinct-zero incumbent is 857313/1000000 and the simple-zero incumbent is 714626/1000000. Use the **exact rational** proved by your project as its candidate score.

## Prepare one track

From a fresh checkout, run:

```bash
git clone https://github.com/josusanmartin/riemann-proof-staging.git
cd riemann-proof-staging
scripts/setup.sh
export WORK="$PWD/work/simple"
# Replace P and Q with your exact positive integer numerator and denominator.
python3 scripts/prepare.py simple-zeros P Q "$WORK"
scripts/spec.sh
```

For the other proof, use `critical-line` and a different work directory. Both tracks reuse the installed toolchain and runtime. Use matching compiled project modules if you already have them. A different Lean version or dependency revision can require rebuilding.

## Connect your project and export

1. Open the generated `$WORK/Solution/Candidate.lean`. It contains the exact three theorem signatures for this track. Add imports of your project modules and replace the three `sorry` bodies with proofs from your project. If your project already declares these theorems at the root, use a wrapper that imports those declarations without redeclaring them. Keep the bound definitions from the generated `ChallengeDeps.CandidateSpec`.
   For example, if the generated cumulative goal is already proved by a theorem in your project, its body can be `by exact MyProject.myCumulativeBound`. Replace that illustrative name with yours. If your theorem requires RH, use the supplied `riemannHypothesis` where the types match. The checker follows the theorem dependencies back through the export.
2. Point Lean at the directories containing your built modules. Use the library roots, such as your project’s `.lake/build/lib/lean` and any additional compatible dependency roots. Do not include alternative copies of the board foundation. The helper compiles the wrapper against the RH interface, then links against the pinned proof of RH for export.
3. Run:

```bash
export PROJECT_LEAN_PATH=/absolute/path/to/project/.lake/build/lib/lean
scripts/export.sh
```

If you need to build an additional adapter module against the generated definitions, `source scripts/env.sh` in Bash after setting `WORK` and `PROJECT_LEAN_PATH`. Use the toolchain and paths it exports.

The result is `$WORK/solution.ndjson.zst` and a SHA-256. It contains the declarations and dependencies needed by the checker. Raw Lean source, a build log or a directory of compiled modules alone is insufficient. You can build your shared library once and produce a separate export per track.

## Submit for a staging check

Upload each compressed export to a **public GitHub release** under a name ending in `.ndjson.zst`. Open the form above for each track with its URL, compressed SHA-256, exact fraction and pinned source link. Keep private source and private download credentials out of public issues. If your project is private or the export exceeds the pilot limits, contact Josu before uploading anything. You can send the sizes and stage timings first.

The standard staging runner admits files below 2 GiB compressed and below 8 GiB expanded. Checker limits are 13 GiB RAM and five hours elapsed. A limit hit is inconclusive. A maintainer reviews the issue and starts the replay. Filing an issue cannot launch compute. Only the exported data reaches the isolated checker, which has no network access. Staging results do not reserve a production submission slot.

## What gets checked

The board generates its own reference from the frozen incumbent, submitted rational and track. It specifies strict improvement and the matching lower bound in **both** height intervals. The checker compares target statements, verifies the axiom allowlist and replays the same certificate with both nanoda and Lean. The submitter supplies only the candidate side. See the [pinned checking code](https://github.com/josusanmartin/riemann/blob/10ccc59d8c442f94579320ad13476d998c558597/boat/compact/check-export.sh).
