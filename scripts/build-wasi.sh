#!/bin/bash
set -euo pipefail

ROOT_DIR=$(cd -- "$(dirname -- "$0")/.." && pwd)
UPSTREAM_DIR=${UPSTREAM_DIR:-$ROOT_DIR/upstream/xz}
BUILD_DIR=${BUILD_DIR:-$ROOT_DIR/build/wasi}
OUT_DIR=${OUT_DIR:-$ROOT_DIR/dist}
CMAKE=${CMAKE:-cmake}
CLANG=${CLANG:-clang}
WASI_TARGET=${WASI_TARGET:-wasm32-wasi}
USER_SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH-}

if [ -f "$ROOT_DIR/upstream.env" ]; then
	. "$ROOT_DIR/upstream.env"
fi

if [ -n "${USER_SOURCE_DATE_EPOCH}" ]; then
	SOURCE_DATE_EPOCH=$USER_SOURCE_DATE_EPOCH
fi

if [ -n "${WASI_SYSROOT-}" ]; then
	:
elif [ -n "${WASI_SDK_PATH-}" ] && [ -d "$WASI_SDK_PATH/share/wasi-sysroot" ]; then
	WASI_SYSROOT=$WASI_SDK_PATH/share/wasi-sysroot
elif [ -d /usr/share/wasi-sysroot ]; then
	WASI_SYSROOT=/usr/share/wasi-sysroot
elif [ -d /usr/include/wasm32-wasi ]; then
	WASI_SYSROOT=/usr
else
	WASI_SYSROOT=/usr/share/wasi-sysroot
fi

AR_BIN=${AR_BIN:-$(command -v llvm-ar || command -v ar)}
RANLIB_BIN=${RANLIB_BIN:-$(command -v llvm-ranlib || command -v ranlib)}

for cmd in "$CMAKE" ninja "$CLANG" "$AR_BIN" "$RANLIB_BIN"; do
	if ! command -v "$cmd" > /dev/null 2>&1; then
		echo "ERROR: Required command not found: $cmd" >&2
		exit 1
	fi
done

if [ ! -d "$UPSTREAM_DIR" ] || [ ! -f "$UPSTREAM_DIR/CMakeLists.txt" ]; then
	echo "ERROR: Upstream source tree missing at $UPSTREAM_DIR" >&2
	echo "Run: git submodule update --init --checkout" >&2
	exit 1
fi

if [ ! -d "$WASI_SYSROOT" ]; then
	echo "ERROR: WASI sysroot not found: $WASI_SYSROOT" >&2
	echo "Install a WASI sysroot and compiler runtime, or set WASI_SYSROOT manually." >&2
	exit 1
fi

mkdir -p "$BUILD_DIR" "$OUT_DIR"

export TZ=UTC
export LC_ALL=C
export LANG=C
if [ -n "${SOURCE_DATE_EPOCH-}" ]; then
	export SOURCE_DATE_EPOCH
fi

"$CMAKE" -S "$UPSTREAM_DIR" -B "$BUILD_DIR" -G Ninja \
	-DCMAKE_C_COMPILER="$CLANG" \
	-DCMAKE_C_COMPILER_TARGET="$WASI_TARGET" \
	-DCMAKE_SYSROOT="$WASI_SYSROOT" \
	-DCMAKE_BUILD_TYPE=Release \
	-DCMAKE_AR="$AR_BIN" \
	-DCMAKE_RANLIB="$RANLIB_BIN" \
	-DBUILD_SHARED_LIBS=OFF \
	-DBUILD_TESTING=OFF \
	-DCMAKE_BUILD_WITH_INSTALL_RPATH=ON \
	-DCMAKE_SKIP_RPATH=ON \
	-DXZ_DOC=OFF \
	-DXZ_NLS=OFF \
	-DXZ_SANDBOX=no \
	-DXZ_THREADS=no \
	-DXZ_TOOL_LZMADEC=OFF \
	-DXZ_TOOL_LZMAINFO=OFF \
	-DXZ_TOOL_XZ=OFF \
	-DXZ_TOOL_XZDEC=OFF

"$CMAKE" --build "$BUILD_DIR" --target liblzma

cp "$BUILD_DIR/liblzma.a" "$OUT_DIR/liblzma.a"

"$CLANG" --target="$WASI_TARGET" --sysroot="$WASI_SYSROOT" \
	-nostartfiles \
	-Wl,--no-entry \
	-Wl,--export-all \
	-Wl,--whole-archive "$BUILD_DIR/liblzma.a" -Wl,--no-whole-archive \
	-Wl,--allow-undefined \
	-o "$OUT_DIR/liblzma.wasm"

{
	echo "UPSTREAM_TAG=${UPSTREAM_TAG-unknown}"
	echo "UPSTREAM_COMMIT=${UPSTREAM_COMMIT-unknown}"
	echo "SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH-unknown}"
	echo "WASI_TARGET=$WASI_TARGET"
	echo "WASI_SYSROOT=$WASI_SYSROOT"
} > "$OUT_DIR/build-info.txt"

sha256sum "$OUT_DIR/liblzma.a" "$OUT_DIR/liblzma.wasm" > "$OUT_DIR/SHA256SUMS"

echo "Built: $OUT_DIR/liblzma.a"
echo "Built: $OUT_DIR/liblzma.wasm"
