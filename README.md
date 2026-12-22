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

## Records kept elsewhere

Planned, not running yet: Vértice Criativo copying the weekly records into the public dataset [Vertice-Criativo/lean-proof-replays](https://huggingface.co/datasets/Vertice-Criativo/lean-proof-replays), next to its from-source replays on other machines. No credential for that copy will live in this repository.

License: CC0-1.0.
