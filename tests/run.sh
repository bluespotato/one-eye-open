#!/bin/bash
# Runs all tests at the same time. Needs no root and changes nothing on your Mac.
set -uo pipefail
cd "$(dirname "$0")/.."
out=$(mktemp -d)

app_tests() { swiftc -parse-as-library app/Core.swift app/Icon.swift tests/CoreTests.swift -o "$out/core-tests" && "$out/core-tests"; }

app_tests                 > "$out/app.txt" 2>&1 & a=$!
bash tests/helper.test.sh > "$out/helper.txt" 2>&1 & h=$!
bash tests/setup.test.sh  > "$out/setup.txt" 2>&1 & s=$!

status=0
for job in "app $a" "helper $h" "setup $s"; do
  wait "${job#* }" || status=1
  echo "== ${job% *}"; cat "$out/${job% *}.txt"
done
exit "$status"
