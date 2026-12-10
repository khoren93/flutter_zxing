#!/usr/bin/env bash

# Runs the example app's integration tests on one device: every file of
# integration_test/ that ends in _test.dart, one per run, but those of the
# browser (make web-test). There is one, app_test.dart, which runs all the
# parts in a single launch of the app: a desktop app cannot be started a
# second time within one `flutter test` ("Unable to start the app on the
# device"), and every launch is a build, an install and a start of its own.
#
# Usage: scripts/run_integration_tests.sh [device]
#   device: passed to `flutter test -d`; omit it to use the only device attached.
#           `linux` runs the tests under a virtual X server.
#
# Why the time limit: on CI runners the app sometimes never connects to
# `flutter test` after it has been launched, mostly on the iOS simulator, and
# the run then waits until the whole job times out. A run that takes longer than
# RUN_TIMEOUT seconds (the first iOS build alone takes about 9 minutes there)
# is stopped and retried once. A test that fails is not
# retried. Windows has no time limit: there a hung run waits for the job's.

set -uo pipefail

DEVICE="${1:-}"
RUN_TIMEOUT="${RUN_TIMEOUT:-1080}"

cd "$(git rev-parse --show-toplevel)/example"

run() {
  local cmd=(flutter test "$1")
  if [ -n "$DEVICE" ]; then
    cmd+=(-d "$DEVICE")
  fi
  if [ "$DEVICE" == "linux" ]; then
    # `-a` picks a free display: the Xvfb of the previous run may still hold :99.
    cmd=(xvfb-run -a "${cmd[@]}")
  fi
  if [ "${RUNNER_OS:-}" == "Windows" ]; then
    "${cmd[@]}"
  elif [ "$(uname -s)" == "Linux" ]; then
    # GNU timeout stops the whole process group: xvfb-run, Xvfb, flutter
    # and the app, so that the retry does not run beside them. A hung run
    # reports 142, as below.
    timeout -k 30 "$RUN_TIMEOUT" "${cmd[@]}"
    local status=$?
    if [ "$status" -eq 124 ] || [ "$status" -eq 137 ]; then
      return 142
    fi
    return "$status"
  else
    # `alarm` survives `exec`, so the run is killed with SIGALRM (status 142).
    perl -e 'alarm shift; exec @ARGV' "$RUN_TIMEOUT" "${cmd[@]}"
  fi
}

for test in integration_test/*_test.dart; do
  # Tests of the browser (make web-test) have nothing to run on a device.
  if grep -q "^@TestOn('browser')" "$test"; then
    continue
  fi
  for attempt in 1 2; do
    run "$test"
    status=$?
    if [ "$status" -eq 0 ]; then
      break
    fi
    if [ "$status" -ne 142 ] || [ "$attempt" -eq 2 ]; then
      echo "$test failed (exit status $status)" >&2
      exit "$status"
    fi
    echo "::warning::$test hung and was stopped after ${RUN_TIMEOUT}s, retrying"
  done
done
