#!/usr/bin/env bash
# One command Maestro E2E run on an iOS simulator:
# simulator -> backend -> build + install -> flows -> PASS/FAIL.
#
#   ./scripts/maestro_test.sh                          # build, install, all flows
#   ./scripts/maestro_test.sh --no-build               # use the installed app
#   ./scripts/maestro_test.sh --record                 # also record the screen
#   ./scripts/maestro_test.sh .maestro/checkout.yaml   # one flow
#
# DEVICE=<udid> picks a specific simulator.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_ID="com.example.flightBooking"
APP_PATH="$ROOT/build/ios/iphonesimulator/Runner.app"
BACKEND_URL="http://localhost:8080" # fixed in NetworkConstants.baseUrl
BACKEND_LOG="${TMPDIR:-/tmp}/flight_booking_backend.log"
RECORD_DIR="$ROOT/.maestro/recordings" # ignored by .maestro/.gitignore
BACKEND_PID=""
RECORD_PID=""
export MAESTRO_CLI_NO_ANALYTICS=1

step() { printf '\n==> %s\n' "$*"; }
fail() { echo "FAIL: $*" >&2; exit 1; }

build=true
record=false
target="$ROOT/.maestro"
for arg in "$@"; do
  case "$arg" in
    --build) build=true ;;
    --no-build) build=false ;;
    --record) record=true ;;
    -h | --help) sed -n '2,10p' "$0"; exit 0 ;;
    -*) fail "unknown option $arg (see --help)" ;;
    *) target="$arg" ;;
  esac
done

# SIGINT lets simctl finalize the video file.
stop_recording() {
  [ -n "$RECORD_PID" ] || return 0
  kill -INT "$RECORD_PID" 2>/dev/null || true
  wait "$RECORD_PID" 2>/dev/null || true
  RECORD_PID=""
}

# Stops only what this script started (a running backend is left alone).
cleanup() {
  stop_recording
  [ -n "$BACKEND_PID" ] || return 0
  pkill -P "$BACKEND_PID" 2>/dev/null || true
  kill "$BACKEND_PID" 2>/dev/null || true
}
trap cleanup EXIT

command -v maestro >/dev/null || fail "maestro is not installed"

step "Simulator"
booted_iphone() { xcrun simctl list devices booted | grep iPhone | grep -oE '[0-9A-F-]{36}' | head -1; }
device="${DEVICE:-$(booted_iphone || true)}"
if [ -z "$device" ]; then
  # Runtimes are listed oldest first, so the last iPhone is on the newest iOS.
  device="$(xcrun simctl list devices available | grep iPhone | grep -oE '[0-9A-F-]{36}' | tail -1 || true)"
  [ -n "$device" ] || fail "no available iPhone simulator"
fi
xcrun simctl bootstatus "$device" -b >/dev/null # boots if needed, then waits
# Show the window: Simulator.app, or DeviceHub.app which replaced it in Xcode 27.
xcode="$(xcode-select -p)"
open "$xcode/Applications/Simulator.app" 2>/dev/null ||
  open "$xcode/../Applications/DeviceHub.app" 2>/dev/null ||
  echo "No simulator window app found, continuing headless"
echo "Using $device"

step "Backend"
backend_up() { curl -fsS --max-time 2 "$BACKEND_URL/health" >/dev/null 2>&1; }
if backend_up; then
  echo "Already running on :8080"
else
  echo "Starting (log: $BACKEND_LOG)"
  (cd "$ROOT/backend" && dart pub get >/dev/null && exec dart run bin/server.dart) >"$BACKEND_LOG" 2>&1 &
  BACKEND_PID=$!
  for _ in $(seq 60); do
    backend_up && break
    sleep 1
  done
  backend_up || fail "backend did not start, see $BACKEND_LOG"
fi
curl -fsS -X POST "$BACKEND_URL/debug/reset" >/dev/null
echo "State reset"

step "App"
if $build; then
  (cd "$ROOT" && flutter build ios --simulator) || fail "build failed"
  xcrun simctl install "$device" "$APP_PATH"
  echo "Installed $APP_ID"
else
  echo "Build skipped"
fi
xcrun simctl get_app_container "$device" "$APP_ID" >/dev/null 2>&1 ||
  fail "$APP_ID is not installed, run without --no-build"

video=""
if $record; then
  step "Recording"
  mkdir -p "$RECORD_DIR"
  video="$RECORD_DIR/maestro_$(date +%Y%m%d_%H%M%S).mp4"
  set -m # own process group with default SIGINT handling
  xcrun simctl io "$device" recordVideo --codec=h264 "$video" >/dev/null 2>&1 &
  RECORD_PID=$!
  set +m
  sleep 2
  kill -0 "$RECORD_PID" 2>/dev/null || fail "screen recording did not start"
  echo "$video"
fi

step "Flows"
status=0
maestro --device "$device" test "$target" || status=$?
stop_recording

step "Summary"
if [ "$status" -eq 0 ]; then
  echo "PASS (maestro exit code 0)"
else
  echo "FAIL (maestro exit code $status)"
fi
[ -z "$video" ] || echo "Video: $video"
exit "$status"
