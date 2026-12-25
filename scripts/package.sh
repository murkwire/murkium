#!/bin/bash
# Pack a finished build into build/release/murkium-VERSION-linux-x64.tar.xz
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
out="$root/build/work/build/src/out/Default"
name="murkium-$(cat "$root/upstream/ungoogled-chromium/chromium_version.txt")-linux-x64"
stage="$root/build/release/$name"

rm -rf "${root:?}/build/release"
mkdir -p "$stage/licences"

# The files the browser needs to run
for file in chrome chrome_100_percent.pak chrome_200_percent.pak chrome_crashpad_handler \
    icudtl.dat libEGL.so libGLESv2.so libqt5_shim.so libqt6_shim.so libvk_swiftshader.so \
    libvulkan.so.1 locales product_logo_48.png resources.pak v8_context_snapshot.bin \
    vk_swiftshader_icd.json; do
    cp -r "$out/$file" "$stage/"
done
find "$stage/locales" -name '*.info' -delete
mv "$stage/chrome" "$stage/murkium"
strip --strip-unneeded "$stage/murkium" "$stage/chrome_crashpad_handler" "$stage"/*.so "$stage/libvulkan.so.1"
"$root/scripts/extensions.sh" "$stage"
cp "$root/LICENSE" "$root"/LICENSES/* "$stage/licences/"

tar -C "$root/build/release" -I 'xz -T0 -6' -cf "$stage.tar.xz" "$name"
echo "Packed $stage.tar.xz"
