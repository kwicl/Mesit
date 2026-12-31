#!/usr/bin/env bash
# Construit la version web dans build/web. Installe Flutter s'il est absent (Vercel).
set -euo pipefail
cd "$(dirname "$0")/.."

flutter_version=3.50.4
if ! command -v flutter >/dev/null; then
  sdk="${TMPDIR:-/tmp}/flutter"
  [ -d "$sdk" ] || git clone --quiet --depth 1 --branch "$flutter_version" \
    https://github.com/flutter/flutter.git "$sdk"
  export PATH="$sdk/bin:$PATH"
  git config --global --add safe.directory "$sdk"
fi

flutter pub get
dart compile js -O2 --no-source-maps -o web/drift_worker.js tool/drift_worker.dart
flutter build web --release --no-web-resources-cdn \
  --dart-define=SUPABASE_URL="${SUPABASE_URL:-}" \
  --dart-define=SUPABASE_PUBLISHABLE_KEY="${SUPABASE_PUBLISHABLE_KEY:-}"
