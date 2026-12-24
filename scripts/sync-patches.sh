#!/bin/bash
set -euo pipefail

patches="$1"
src="$2"
vanilla="${3:-0}"
applied="$src/.murkium-applied"

wanted=()
if [ "$vanilla" != 1 ]; then
    mapfile -t wanted < <(sed -e 's/#.*//' -e 's/[[:space:]]*$//' "$patches/series" | grep . || true)
fi

want="$(for p in "${wanted[@]}"; do cat "$patches/$p"; done | sha256sum)"
mkdir -p "$applied"
have="$(cat "$applied/hash" 2>/dev/null || sha256sum < /dev/null)"
if [ "$want" = "$have" ]; then
    echo "Murkwire patches: ${#wanted[@]} in place"
    exit 0
fi
echo "unfinished" > "$applied/hash"

run_patch() { patch -p1 --fuzz=0 --no-backup-if-mismatch -d "$src" "$@"; }

# Take off the old patches, newest first.
for old in $(ls -r "$applied" | grep '\.patch$' || true); do
    run_patch -R -f -i "$applied/$old"
    rm "${applied:?}/${old:?}"
done

n=0
for p in "${wanted[@]}"; do
    run_patch -N --dry-run -i "$patches/$p" >/dev/null ||
        { echo "Patch does not apply: $p" >&2; exit 1; }
    run_patch -N -i "$patches/$p"
    n=$((n + 1))
    cp "$patches/$p" "$applied/$(printf '%04d' "$n").patch"
done
echo "$want" > "$applied/hash"
echo "Murkwire patches: $n applied"
