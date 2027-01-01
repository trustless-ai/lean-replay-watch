#!/bin/bash
# Build lean4export at a pinned commit with a pinned Lean toolchain, and check the binary against its pinned sha256.
# An export must be made by a lean4export built for the exact Lean version that compiled the project.
# Defaults: tag v4.33.0 built with Lean 4.33.1 (no v4.33.1 tag exists); writes export format 3.1.0.
# Needs git and elan on PATH. Usage: tools/lean4export.sh [DIR]
set -euo pipefail
L4E_COMMIT=${L4E_COMMIT:-15f6055e299ad5b89345e533cc2192f4cc00f659}   # leanprover/lean4export tag v4.33.0
LEAN_TOOLCHAIN=${LEAN_TOOLCHAIN:-leanprover/lean4:v4.33.1}
EXPECT=${EXPECT:-805ab4cc6a88dcef109644d201c3142261f524aecaf58b04913a9f029e21e9b5}
DIR=${1:-lean4export-build}
git clone -q https://github.com/leanprover/lean4export.git "$DIR"
cd "$DIR"
git checkout -q "$L4E_COMMIT"
echo "$LEAN_TOOLCHAIN" > lean-toolchain
lake build
got=$(sha256sum .lake/build/bin/lean4export | cut -c1-64)
echo "lean4export at $L4E_COMMIT with $LEAN_TOOLCHAIN: $got"
[ "$got" = "$EXPECT" ] || { echo "differs from the pinned $EXPECT"; exit 1; }
