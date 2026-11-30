#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

DESTINATION="${DESTINATION:-platform=iOS Simulator,name=iPhone 16 Plus,OS=18.4}"

echo "==> ByeByeDpi iOS unit tests"
echo "    destination: $DESTINATION"

xcodebuild \
  -scheme ByeByeDpi \
  -destination "$DESTINATION" \
  -only-testing:ByeByeDpiTests \
  test | tee /tmp/byebyedpi-ios-tests.log | tail -n 80

if rg -q "TEST SUCCEEDED" /tmp/byebyedpi-ios-tests.log; then
  echo "OK: TEST SUCCEEDED"
  exit 0
fi
echo "FAIL: see /tmp/byebyedpi-ios-tests.log"
exit 1
