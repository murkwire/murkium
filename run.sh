#!/bin/bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
chrome="$root/build/work/build/src/out/Default/chrome"
[ -x "$chrome" ] || { echo "Not built yet. Run ./build.sh first." >&2; exit 1; }
exec "$chrome" --user-data-dir="$root/build/profile" "$@"
