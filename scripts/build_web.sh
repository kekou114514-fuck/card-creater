#!/usr/bin/env bash
set -euo pipefail

SERVE="${1:-}"

echo "==> Enable Flutter web"
flutter config --enable-web

echo "==> Ensure web platform files"
flutter create --platforms=web .

echo "==> Install dependencies"
flutter pub get

echo "==> Build web release"
flutter build web --release

echo "Done. Output: build/web"

if [[ "$SERVE" == "--serve" ]]; then
  echo "==> Serve build/web at http://localhost:8080"
  python3 -m http.server 8080 --directory build/web
fi
