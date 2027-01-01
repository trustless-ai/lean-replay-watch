#!/bin/bash
# Behaviour check for the kernels on two tiny exports (made with the lean4export above from the .lean files here):
#   good.ndjson: theorem replayFixtureGood : True := True.intro
#   bad.ndjson:  replayFixtureUnchecked, stated False with value True.intro, written without the kernel check
# con-leche must accept good and reject bad. nanoda must accept good; on bad this build stops at an assertion
# (exit 101, 'assertion failed: self.def_eq(u, v)'), which is recorded, not counted as a rejection.
# Usage: tools/fixtures/check.sh KERNEL_BIN_DIR
set -uo pipefail
K=$1; F=$(cd "$(dirname "$0")" && pwd); fail=0
nj(){ printf '{"use_stdin":false,"export_file_path":"%s","permitted_axioms":["propext","Classical.choice","Quot.sound"],"unpermitted_axiom_hard_error":true,"num_threads":1,"nat_extension":true,"string_extension":true}\n' "$1"; }
"$K/con-leche" "$F/good.ndjson" > cl-good.log 2>&1; rc=$?
if [ $rc = 0 ] && grep -q 'con-leche: accepted' cl-good.log; then echo "ok   con-leche accepts good"; else echo "FAIL con-leche on good: exit $rc"; fail=1; fi
"$K/con-leche" "$F/bad.ndjson" > cl-bad.log 2>&1; rc=$?
if [ $rc = 1 ] && grep -q 'con-leche: invalid:' cl-bad.log; then echo "ok   con-leche rejects bad"; else echo "FAIL con-leche on bad: exit $rc"; fail=1; fi
nj "$F/good.ndjson" > nd-good.json; "$K/nanoda_bin" nd-good.json > nd-good.log 2>&1; rc=$?
if [ $rc = 0 ] && [ ! -s nd-good.log ]; then echo "ok   nanoda accepts good"; else echo "FAIL nanoda on good: exit $rc"; fail=1; fi
nj "$F/bad.ndjson" > nd-bad.json; "$K/nanoda_bin" nd-bad.json > nd-bad.log 2>&1; rc=$?
if [ $rc = 101 ] && grep -q 'assertion failed: self.def_eq(u, v)' nd-bad.log; then echo "note nanoda on bad: stops at the type assertion (exit 101), as documented"; elif [ $rc = 0 ]; then echo "FAIL nanoda accepted bad"; fail=1; else echo "note nanoda on bad: exit $rc (changed behaviour; read nd-bad.log)"; fi
exit $fail
