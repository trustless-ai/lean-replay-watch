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

## Drift check (weekly, after the replay)

`drift.yml` runs every Wednesday at 06:30 UTC, after the replay, with recompute-kit's `bin/recompute-drift` (pinned by
commit and hash). It checks whether anything we cite or depend on has moved upstream, using the pins in `drift/pins.json`:
the dataset revision EthLib's `SOUNDNESS.md` cites, leanVM's `KernelReplay.lean`, lean-sphincs' Lean version and elan
installer pin, the `lean-kernel-replay` version this repo pins, whether EthLib still replays `pq` on x86-64 only (the reason the `ethlib-pq` job exists), and the FlashProve and Rattle commits our published
re-checks describe. lean-sphincs `main` is not pinned there, because the replay above follows it.

Each pin comes out UNCHANGED, CHANGED (both values shown) or UNREACHABLE. A CHANGED pin fails the run; an UNREACHABLE one
fails too, labelled separately, so "upstream moved" and "couldn't check" never look alike. What it does not establish:
whether a change matters. It says that something moved, and what to look at.

## Records kept elsewhere

Planned, not running yet: Vértice Criativo copying the weekly records into the public dataset [Vertice-Criativo/lean-proof-replays](https://huggingface.co/datasets/Vertice-Criativo/lean-proof-replays), next to its from-source replays on other machines. No credential for that copy will live in this repository.

License: CC0-1.0.
