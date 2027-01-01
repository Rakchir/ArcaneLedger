#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
runner=${LUA:-texlua}
for suite in maintenance201 release20 display191 shop19 perf181 gear18 tooltip173 shop172 shopping17 performance171
do
  for locale in enUS esES esMX
  do
    echo "Testing $suite $locale"
    "$runner" "tests/$suite.lua" "$locale"
  done
done
echo "30 offline checks passed"
