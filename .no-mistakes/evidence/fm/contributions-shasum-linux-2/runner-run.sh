#!/usr/bin/env bash
# usage: run.sh <src-root> <out-log> <tests...>
# Runs selected tests from the gate worktree's test file against the bin/ under <src-root>.
WT={run-worktree}
src=$1 log=$2; shift 2
runner=$(mktemp /tmp/nm-runner-01M8/t.XXXX)
awk -v lib="$src/tests/lib.sh" -v list="$*" '
  /^\. "\$\(dirname/ && /lib.sh"$/ { print ". \"" lib "\""; next }
  /^for test_name in / { if (ENVIRON["EXTRA"] != "") print ". \"" ENVIRON["EXTRA"] "\"";  print "for test_name in " list "; do"; next }
  { print }' "$WT/tests/fm-contributions.test.sh" > "$runner"
grep -n '^for test_name\|lib.sh"$' "$runner"
cd "$src" && timeout 600 bash "$runner" > "$log" 2>&1
rc=$?
cat "$log"
echo "exit=$rc"
