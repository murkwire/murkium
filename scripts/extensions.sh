#!/bin/bash
# Put the extensions from extensions/list.txt next to the browser, which installs them on first launch
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
dest="${1:-$root/build/work/build/src/out/Default}/extensions"
cache="$root/build/extensions"

mkdir -p "$cache"
rm -rf "${dest:?}"
mkdir "$dest"

while read -r id version sha256 url; do
    crx="$cache/$sha256.crx"
    if [ ! -f "$crx" ]; then
        curl -fsSL --retry 3 --proto '=https' -o "$crx.part" "$url"
        echo "$sha256  $crx.part" | sha256sum -c --quiet || { echo "Wrong checksum: $url" >&2; exit 1; }
        mv "$crx.part" "$crx"
    fi
    cp "$crx" "$dest/$id.crx"
    echo "{\"external_crx\": \"$id.crx\", \"external_version\": \"$version\"}" > "$dest/$id.json"
done < <(grep -v '^#' "$root/extensions/list.txt")
echo "Extensions: $(ls "$dest"/*.crx | wc -l) added"
