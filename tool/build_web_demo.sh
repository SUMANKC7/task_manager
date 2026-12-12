#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
flutter build web --web-content-hash --no-web-resources-cdn --pwa-strategy=none
python3 tool/generate_service_worker.py build/web
