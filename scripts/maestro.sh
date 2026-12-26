#!/usr/bin/env bash
# Build the dev debug APK, install it, start the stub API and run Maestro.
#   bash scripts/maestro.sh [--no-build] [maestro test args/flows...]
# Android only (iOS: see docs/MAESTRO.md). Needs: flutter, adb, maestro, node.
set -euo pipefail
cd "$(dirname "$0")/.."

BUILD=1
[ "${1:-}" = "--no-build" ] && { BUILD=0; shift; }
PORT=8080
APK=build/app/outputs/flutter-apk/app-debug.apk
APP_ID="${APP_ID:-com.alexxy.flutter_all_template}"
ADB=(adb)
if [ -n "${ANDROID_SERIAL:-}" ]; then
  ADB=(adb -s "$ANDROID_SERIAL")
fi

for bin in maestro adb node; do
  command -v "$bin" >/dev/null || { echo "error: '$bin' not found on PATH (see docs/MAESTRO.md)" >&2; exit 1; }
done
"${ADB[@]}" get-state >/dev/null 2>&1 || { echo "error: no Android emulator/device (run 'adb devices')" >&2; exit 1; }

[ ! -f scripts/firebase_init.sh ] || bash scripts/firebase_init.sh >/dev/null  # placeholder Firebase config if absent
if [ "$BUILD" = 1 ]; then
  command -v flutter >/dev/null || { echo "error: 'flutter' not found" >&2; exit 1; }
  [ -f env/dev.json ] || { echo "error: env/dev.json missing (copy env/dev.example.json to env/dev.json)" >&2; exit 1; }
  # localhost is reverse-forwarded to this machine (works on emulators and
  # USB devices); debug builds allow cleartext HTTP to it.
  flutter build apk --debug --dart-define-from-file=env/dev.json \
    --dart-define=BASE_URL="http://localhost:$PORT/api/v1/"
fi
[ -f "$APK" ] || { echo "error: $APK missing; run without --no-build" >&2; exit 1; }
"${ADB[@]}" install -r "$APK"

cleanup() {
  if [ -n "${STUB:-}" ]; then
    kill "$STUB" 2>/dev/null || true
  fi
  "${ADB[@]}" reverse --remove "tcp:$PORT" >/dev/null 2>&1 || true
}
trap cleanup EXIT

"${ADB[@]}" reverse "tcp:$PORT" "tcp:$PORT" >/dev/null
node .maestro/stub_server.mjs "$PORT" &
STUB=$!

ready=0
for _ in $(seq 1 40); do
  if ! kill -0 "$STUB" 2>/dev/null; then
    echo "error: stub server exited unexpectedly" >&2
    exit 1
  fi
  if node -e "fetch('http://127.0.0.1:$PORT/api/v1/todos').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))" >/dev/null 2>&1; then
    ready=1
    break
  fi
  sleep 0.25
done
[ "$ready" = 1 ] || { echo "error: stub server did not become ready on port $PORT within 10s" >&2; exit 1; }

maestro test -e "APP_ID=$APP_ID" "${@:-.maestro/flows}"
