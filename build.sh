#!/bin/bash
# Builds the browser. Check the README for more info
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$root/build/work"
image="murkium-builder"
vanilla=0

mkdir -p "$root/build"
exec 9>"$root/build/.lock"
flock -n 9 || { echo "Another build is already running." >&2; exit 1; }

case "${1:-}" in
    "") ;;
    --vanilla) vanilla=1 ;;
    --clean) rm -rf "${root:?}/build/work/build/src"; echo "Cleaned."; exit 0 ;;
    *) sed -n '2,6s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac

docker info >/dev/null 2>&1 ||
    { echo "Can't reach Docker. See 'One-time setup' in docs/BUILDING.md." >&2; exit 1; }

[ -f "$root/upstream/ungoogled-chromium/chromium_version.txt" ] ||
    git -C "$root" submodule update --init --recursive
version="$(cat "$root/upstream/ungoogled-chromium/chromium_version.txt")"

pin="$(git -C "$root/upstream" rev-parse HEAD)"
if [ -d "$work/build/src" ] && [ "$(cat "$work/.pin" 2>/dev/null)" != "$pin" ]; then
    echo "The source tree is from another upstream version. Run ./build.sh --clean first." >&2
    exit 1
fi

mkdir -p "$work"
rsync -a --delete --exclude=.git --exclude=/build --exclude=/.pin "$root/upstream/" "$work/"
echo "$pin" > "$work/.pin"

if [ -z "${JOBS:-}" ]; then
    JOBS=$(( $(awk '/^MemTotal/ {print $2}' /proc/meminfo) / 1572864 ))
    (( JOBS <= $(nproc) )) || JOBS=$(nproc)
    (( JOBS >= 1 )) || JOBS=1
fi

echo "Building $version with $JOBS jobs (vanilla=$vanilla)"
[ -n "${KEEP_IMAGE:-}" ] || docker buildx build --load -t "$image" -f "$work/docker/build.Dockerfile" "$work/docker"
docker run --rm -i -u "$(id -u):$(id -g)" \
    -e JOBS="$JOBS" -e VANILLA="$vanilla" -e TIME_LIMIT="${TIME_LIMIT:-}" \
    -v "$work:/repo" \
    -v "$root/patches:/murkium/patches:ro" \
    -v "$root/scripts:/murkium/scripts:ro" \
    -v "$root/branding:/murkium/branding:ro" \
    "$image" bash /murkium/scripts/build-in-container.sh

if [ "$vanilla" = 1 ]; then
    rm -rf "${work:?}/build/src/out/Default/extensions"
else
    "$root/scripts/extensions.sh"
fi

echo "Finished! Start it with ./run.sh"
