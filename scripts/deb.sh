#!/bin/bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
version="$(cat "$root/upstream/ungoogled-chromium/chromium_version.txt")"
release="$root/build/release"
app="$release/murkium-$version-linux-x64"
stage="$release/deb"
deb="$release/murkium_${version}_amd64.deb"
files="$root/packaging"
[ -d "$app" ] || { echo "Run ./scripts/package.sh first." >&2; exit 1; }

rm -rf "${stage:?}"
mkdir -p "$stage/DEBIAN" "$stage/opt"
cp -r "$app" "$stage/opt/murkium"
install -Dm755 "$files/murkium.sh" "$stage/usr/bin/murkium"
install -Dm644 "$files/murkium.desktop" "$stage/usr/share/applications/murkium.desktop"
install -Dm644 "$files/deb/apparmor" "$stage/etc/apparmor.d/murkium"
install -Dm644 "$root/LICENSE" "$stage/usr/share/doc/murkium/copyright"
install -Dm644 "$root/branding/murkium.svg" "$stage/usr/share/icons/hicolor/scalable/apps/murkium.svg"
for size in 16 24 48 64 128 256; do
    install -Dm644 "$root/branding/overlay/chrome/app/theme/chromium/product_logo_$size.png" \
        "$stage/usr/share/icons/hicolor/${size}x$size/apps/murkium.png"
done
chmod -R u=rwX,go=rX "$stage"

size="$(du -sk "$stage" | cut -f1)"
sed "s/@VERSION@/$version/; s/@SIZE@/$size/" "$files/deb/control" > "$stage/DEBIAN/control"
install -m644 "$files/deb/conffiles" "$stage/DEBIAN/"
install -m755 "$files/deb/postinst" "$files/deb/prerm" "$stage/DEBIAN/"

dpkg-deb --root-owner-group -Zxz --threads-max="$(nproc)" --build "$stage" "$deb"
rm -rf "${stage:?}"
echo "Packed $deb"
