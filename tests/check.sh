#!/usr/bin/env bash
set -euo pipefail
export XDG_DATA_HOME="$(mktemp -d)"
check() {
  godot --headless "$@" 2>&1 | tee "$XDG_DATA_HOME/out.log"
  if grep -E 'ERROR:|SCRIPT ERROR' "$XDG_DATA_HOME/out.log"; then exit 1; fi
}
check --import
check --quit-after 5
check --fixed-fps 60 -s tests/run_tests.gd
grep -q 'ALL TESTS PASSED' "$XDG_DATA_HOME/out.log"
check --fixed-fps 60 -s tests/foundation.gd
grep -q 'FOUNDATION PASSED' "$XDG_DATA_HOME/out.log"
export XDG_DATA_HOME="$(mktemp -d)"
check --fixed-fps 60 -s tests/patch.gd
grep -q 'PATCH PASSED' "$XDG_DATA_HOME/out.log"
export XDG_DATA_HOME="$(mktemp -d)"
check --fixed-fps 60 -s tests/street.gd
grep -q 'STREET PASSED' "$XDG_DATA_HOME/out.log"
export XDG_DATA_HOME="$(mktemp -d)"
check --fixed-fps 60 -s tests/dark.gd
grep -q 'DARK PASSED' "$XDG_DATA_HOME/out.log"
export XDG_DATA_HOME="$(mktemp -d)"
check --fixed-fps 60 -s tests/winter.gd
grep -q 'WINTER PASSED' "$XDG_DATA_HOME/out.log"
export XDG_DATA_HOME="$(mktemp -d)"
check --fixed-fps 60 -s tests/vehicle.gd
grep -q 'VEHICLE PASSED' "$XDG_DATA_HOME/out.log"
export XDG_DATA_HOME="$(mktemp -d)"
check --fixed-fps 60 -s tests/city.gd
grep -q 'CITY PASSED' "$XDG_DATA_HOME/out.log"
export XDG_DATA_HOME="$(mktemp -d)"
check --fixed-fps 60 -s tests/response.gd
grep -q 'RESPONSE PASSED' "$XDG_DATA_HOME/out.log"
