# tools

Pinned recipes for the checker binaries our hand-run reports use, so anyone can rebuild exactly the binaries we ran and get the same hashes. The tools' code stays upstream; this folder only pins it. The workflow `.github/workflows/tools.yml` reruns every recipe on a GitHub-hosted runner whenever this folder changes.

| Tool | Source | Pinned as | sha256 of the binary |
|---|---|---|---|
| `lean4export` | [leanprover/lean4export](https://github.com/leanprover/lean4export) tag v4.33.0, commit `15f6055e`, built with Lean **4.33.1** (there is no v4.33.1 tag; the source builds unchanged). Writes export format 3.1.0. | `lean4export.sh` | `805ab4cc6a88dcef109644d201c3142261f524aecaf58b04913a9f029e21e9b5` |
| `nanoda_bin` | bundled in the official [Lean v4.35.0 release](https://github.com/leanprover/lean4/releases/tag/v4.35.0), asset `lean-4.35.0-linux.tar.zst` (GitHub digest `7289597a…`) | `lean-release-kernels.sh` | `cbf13950fc4a48f635a0beceeb5ed32dd82568b870cfd081b6391c1f2cf02ba5` |
| `con-leche` | the same release | `lean-release-kernels.sh` | `23a32522ea2c79f4ec8b48916272b37a423bda171e57cd83cfcf142eec50e621` |

An export must come from a lean4export built for the exact Lean version that compiled the project, because it reads the compiled `.olean` files. The kernels read the export's text format, so any release's kernels can check it.

## How each kernel reports a verdict

`fixtures/check.sh` runs both kernels on two tiny exports made with the `lean4export` above (sources in `fixtures/*.lean`). A theorem written into its compiled file without the kernel check is the negative control.

| Kernel | Accepts | Rejects | Anything else |
|---|---|---|---|
| con-leche | exit 0, prints `con-leche: accepted …` | exit 1, prints `con-leche: invalid: type mismatch …` | no verdict |
| nanoda (this build) | exit 0, no output | none: a type mismatch stops it at `assertion failed: self.def_eq(u, v)` (panic, exit 101) | no verdict |

So in our reports con-leche is the second kernel whose verdict counts, and it must first reject the negative control (and a swapped-proofs copy of the real export). nanoda's output is recorded as is, not counted as a rejection. Verdicts come from each checker's own output, never from the exit code alone.

## Reproduced on

| Machine | lean4export | nanoda, con-leche |
|---|---|---|
| Synology DS1522+ (AMD Ryzen R1600), Docker `node:22-bookworm`, 1 Jan 2027: built twice in different directories | `805ab4cc…` both times | from the release archive, whose sha256 matches GitHub's digest |
| GitHub-hosted `ubuntu-24.04` | this folder's workflow | this folder's workflow |
