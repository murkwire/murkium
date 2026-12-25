#!/bin/bash
set -euo pipefail

. /repo/scripts/shared.sh
setup_paths

if [ -d "$_src_dir/chrome" ] && [ ! -f "$_src_dir/.domsub.stamp" ]; then
    echo "Source setup was interrupted last time. Run ./build.sh --clean, then try again." >&2
    exit 1
fi

fetch_sources false false ""
apply_patches
apply_domsub

python3 /murkium/scripts/brand.py off "$_src_dir"
bash /murkium/scripts/sync-patches.sh /murkium/patches "$_src_dir" "$VANILLA"
python3 /murkium/scripts/brand.py "$([ "$VANILLA" = 1 ] && echo vanilla || echo on)" "$_src_dir"

[ -x "$CARGO_HOME/bin/rustc" ] || install_rustup
write_gn_args
fix_tool_downloading
rm -f "${_src_dir:?}/third_party/rust-toolchain/crubit/lib/third_party/crubit"
esbuild="${_src_dir:?}/third_party/devtools-frontend/src/node_modules/esbuild"
[ ! -L "$esbuild" ] || rm "$esbuild"
setup_toolchain

cd "$_src_dir"
[ -x out/Default/gn ] ||
    ./tools/gn/bootstrap/bootstrap.py -o out/Default/gn --skip-generate-buildfiles
./out/Default/gn gen out/Default --fail-on-unused-args

# Same settings as upstream's maybe_build, plus a job limit
export RUSTC_BOOTSTRAP=1
export RUSTFLAGS+=' -Clink-args=-Wl,-z,origin -Clink-args=-Wl,-rpath,$ORIGIN/../lib'
${TIME_LIMIT:+timeout -k 5m -s INT "$TIME_LIMIT"} ninja -j "$JOBS" -C out/Default chrome chromedriver
