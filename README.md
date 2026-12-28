# lean-replay-watch

Every week, rebuild a Lean project from source at its latest commit, on **x86_64 and arm64**, and replay every module through Lean's kernel. First watched project: [ethereum/lean-sphincs](https://github.com/ethereum/lean-sphincs) (`formal/`), whose own CI builds on x86_64 only and runs no kernel replay.

## What this does not establish

- That the theorems say what their names suggest, or are the ones you care about. The replay checks that the kernel accepts every declaration; it does not read the statements.
- Anything about a commit it didn't run. Each record names its commit, and a week can pass between runs.
- Anything beyond Lean's kernel and the two checkers it uses (`leanchecker`, and leanVM's single-module `KernelReplay.lean` for modules `leanchecker` crashes on). A bug in the kernel is out of scope.
- Independence from GitHub: the runners are GitHub's. The point is a second architecture and a second build, not a second operator.

## Recompute it yourself

```bash
git clone https://github.com/ethereum/lean-sphincs && cd lean-sphincs/formal
git checkout <commit from the record>
lake exe cache get && lake build --wfail
REPLAY_JOBS=4 /path/to/recompute-kit/bin/lean-kernel-replay leanSphincs.lean AxiomsCheck.lean StatementsCheck.lean Model Scheme Statements Proof Tests
```

Compare your `results.tsv` and `summary.json` with the run's artifact. The workflow in `.github/workflows/replay-watch.yml` is the exact procedure.

## What a run does

1. Checks out the project at its latest commit (or a ref given by hand) on `ubuntu-24.04` and `ubuntu-24.04-arm`.
2. Fetches the tool from trustless-ai/recompute-kit and leanVM's `KernelReplay.lean`, each at a pinned commit, and stops unless each file matches its pinned sha256.
3. Builds the project from source with its own pinned toolchain (Mathlib from its published cache).
4. Runs `bin/lean-kernel-replay`: a negative control that must be rejected, every module in its own process with a time budget, failures run again alone, and the fallback checker only for modules `leanchecker` crashed on, after it too rejects the negative control.
5. Keeps the records (`identity.txt`, `targets.txt`, `results.tsv`, `errors.txt`, `summary.json`) as an artifact for 90 days, and writes the verdict into the run summary.

Verdicts are recompute-kit's tri-state: **verified-good** (every module accepted), **verified-bad** (the kernel rejected a module when it was replayed alone), **UNVERIFIABLE** (a module crashed or ran over budget, or a check could not run). A red run on one architecture and a green one on the other is itself a finding.

## The dependency layer: VCVio, as lean-sphincs uses it

lean-sphincs' proofs rest on VCVio (oracle computations, probability semantics, the hash-based scheme layer). After the
lean-sphincs replay, the same job replays **the VCVio modules that this build of lean-sphincs actually compiled**, at the
exact revision `formal/lake-manifest.json` pins (the step checks that the checked-out VCVio is that revision, and stops if
not). Only built modules are listed, so the step compiles nothing; it has its own records (`lean-sphincs-vcvio-*`) and its
own verdict. Two drift pins watch the manifest: one for any dependency change, one for the VCVio revision itself.
Suggested by Pavlo in the working group, 22 Dec 2026.

What it does not establish: the parts of VCVio that lean-sphincs does not import, or VCVio's own test and example files.

## EthLib `pq` (leanXMSS), weekly on x86_64 and arm64

The second job replays [ethereum/EthLib](https://github.com/ethereum/EthLib)'s `pq` branch, which holds the leanXMSS
formalization (the hash-based signatures validators would use under proposals such as pq-orbit). EthLib's own CI replays
`pq` on x86-64 only, when someone pushes to it: its weekly x86-64 + arm64 replay is a scheduled run, and GitHub runs
scheduled workflows on the default branch (`master`) only. This job fills that gap: every Wednesday, `pq` at its latest
commit is built from source on both architectures and replayed with **EthLib's own `scripts/replay.sh`, unchanged** (its
negative control included), with `REPLAY_BUDGET=1500`. The script's hash and the commit are in each run's summary.

What it does not establish: anything beyond EthLib's own check, run again on a second architecture at a known commit.
The independent from-source replays of `pq@246adf33` on other machines are in the
[lean-proof-replays](https://huggingface.co/datasets/Vertice-Criativo/lean-proof-replays) dataset.

## lean-dojo/FloatLib, weekly on x86_64 and arm64, two checkers

[lean-dojo/FloatLib](https://github.com/lean-dojo/FloatLib) defines floating-point arithmetic in Lean and proves how it
rounds. Its CI builds on x86_64 only and leaves its kernel replay opt-in. `floatlib.yml` runs every Wednesday at 03:41
UTC: it builds `main` from source on both architectures (Mathlib from its published cache), then also builds every module
under `FloatLib/`, since the default target leaves the opt-in modules out. Then it replays all of them twice, and keeps
the two verdicts apart:

1. **FloatLib's own `tests/checks/kernel-replay.sh`, unchanged** (2 processes at a time: one can need 6 GB).
2. **recompute-kit's `lean-kernel-replay`** (negative control first, 1,800 s per module).

The first full trial on `fdbbf094` ([run 51901489881](https://github.com/trustless-ai/lean-replay-watch/actions/runs/51901489881))
passed both on both architectures: FloatLib's replay 1,966 modules and 69,303 constants; the kit verified-good, 1,966 of
1,966, with its negative control rejected. About 2.5 hours per architecture. An earlier trial
([run 51897718289](https://github.com/trustless-ai/lean-replay-watch/actions/runs/51897718289)) built only the default
target: FloatLib's replay stopped at 1,731 of 1,966 and the kit refused ("not built"), so neither passed by mistake.

What it does not establish: FloatLib's other checks (its tests, oracles, timed cases and opt-in exhaustive tier run on
neither architecture here), or anything about real floating-point hardware. The from-source replays and real-CPU rows on
other machines are in the [lean-proof-replays](https://huggingface.co/datasets/Vertice-Criativo/lean-proof-replays) dataset.

## anthropics/crypto-notes: notes 000011 and 000009, and the VCVio revision note 000222 uses, weekly on x86_64 and arm64

[anthropics/crypto-notes](https://github.com/anthropics/crypto-notes) has 223 notes; 17 of them carry a `SOUNDNESS.md`
and a `check.sh`. `crypto-notes.yml` works at a pinned commit (`a9d52cd5`), every Wednesday, and keeps each verdict
apart, never added together.

**Notes 000011** (Bitcoin upgrade: P-521 and SHRINCS) **and 000009** (hash-based PPSS, secret sharing), three verdicts each:

1. **The note's own `check.sh`, unchanged**, with `ONLY=` choosing its proof stages: build, audit, basis, lock, replay,
   and the planted faults of its controls stage.
2. **The note's own `kernels` stage**: con-leche and nanoda, two kernels other than Lean's, shipped in the Lean 4.35.0
   release (pinned by sha256), check the claims from scratch after their own planted faults. `check.sh` reports the two
   kernels together, so this verdict does not say which kernel accepted what.
3. **recompute-kit's `lean-kernel-replay`** over the note's own modules (Lean's kernel, negative control first).

000009's own `kernels` stage runs with `--all`: every declaration of its loaded modules, not only its claims.

**VCVio at `98dc1089`, as note 000222 builds it**, one verdict: the VCVio modules that 000222's own `check.sh`
`libraries()` step builds, replayed with `lean-kernel-replay`. lean-sphincs' VCVio (`f1e63c78`) is replayed above; the
two revisions are two verdicts. 000222's own games are not checked: its `build.py` compiles them outside Lake, in 19
worlds drawn from 12 other notes.

This is our own independent run. crypto-notes takes no PRs or issues, and nothing here was reviewed upstream. The first
manual pass on 000011 ([run 51197290301](https://github.com/trustless-ai/lean-replay-watch/actions/runs/51197290301))
measured the cost: about 16 minutes on x86_64 and 10 on arm64. leanVM's fallback checker does not build with Lean
4.34.1; each run records that, and without it a module `leanchecker` crashes on is UNVERIFIABLE, never a pass. Before
upload, each run checks that the kit's records still match the digests its `summary.json` gives.

What it does not establish: anything about the other 221 notes, 000222's own claims, or these at a commit other than
the pinned one (drift pins say when crypto-notes moves), or that the notes' claims are the right ones. The notes' own
`SOUNDNESS.md` files say what each claim rests on.

## Drift check (weekly, after the replay)

`drift.yml` runs every Wednesday at 06:30 UTC, after the replay, with recompute-kit's `bin/recompute-drift` (pinned by
commit and hash). It checks whether anything we cite or depend on has moved upstream, using the pins in `drift/pins.json`:
the dataset revision EthLib's `SOUNDNESS.md` cites, leanVM's `KernelReplay.lean`, lean-sphincs' Lean version and elan
installer pin, the `lean-kernel-replay` version this repo pins, whether EthLib still replays `pq` on x86-64 only (the reason the `ethlib-pq` job exists), whether FloatLib's CI is still x86-64 only (the reason `floatlib.yml` exists), leanVM's Lean version (its full check needs more than a 16 GB runner, so it is watched, not replayed weekly), and the FlashProve and Rattle commits our published
re-checks describe. lean-sphincs `main` is not pinned there, because the replay above follows it.

Each pin comes out UNCHANGED, CHANGED (both values shown) or UNREACHABLE. A CHANGED pin fails the run; an UNREACHABLE one
fails too, labelled separately, so "upstream moved" and "couldn't check" never look alike. What it does not establish:
whether a change matters. It says that something moved, and what to look at.

## Records kept elsewhere

Reports of the runs done by hand (rattle and AnTT, leanVM, EthLib, FloatLib, lean-sphincs, and findings such as leanchecker's stack and memory limits) are in [trustless-ai/independent-runs](https://github.com/trustless-ai/independent-runs), each dated and linked to its evidence. This repository stays the weekly job; it does not copy those reports.

Planned, not running yet: Vértice Criativo copying the weekly records into the public dataset [Vertice-Criativo/lean-proof-replays](https://huggingface.co/datasets/Vertice-Criativo/lean-proof-replays), next to its from-source replays on other machines. No credential for that copy will live in this repository.

License: CC0-1.0.
