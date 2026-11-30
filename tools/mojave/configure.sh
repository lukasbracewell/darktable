#!/usr/bin/env bash
# Experimental configure/build probe; does not certify runtime compatibility.
set -euo pipefail
root="$(cd "$(dirname "$0")/../.." && pwd)"
[[ "$(uname -s)" == Darwin ]] || { echo "Requires a macOS build host"; exit 1; }
: "${MOJAVE_DEPS:?Set MOJAVE_DEPS to a prefix of x86_64 libraries built for macOS 10.14}"
: "${CC:?Set CC to LLVM clang 16 or newer}"
: "${CXX:?Set CXX to LLVM clang++ 16 or newer}"
export MACOSX_DEPLOYMENT_TARGET=10.14
export PKG_CONFIG_LIBDIR="$MOJAVE_DEPS/lib/pkgconfig:$MOJAVE_DEPS/share/pkgconfig"
export PKG_CONFIG_PATH=""
bash "$root/tools/mojave/preflight.sh"
git -C "$root" submodule update --init --recursive
# Patch only the pinned RawSpeed checkout's explicit deployment guard.
# Keep all compiler and standard-library requirements intact.
python3 "$root/tools/mojave/prepare-rawspeed.py" "$root/src/external/rawspeed"
bash "$root/tools/mojave/audit-binaries.sh" "$MOJAVE_DEPS"
cmake -S "$root" -B "$root/build-mojave" \
  -DCMAKE_OSX_ARCHITECTURES=x86_64 \
  -DCMAKE_OSX_DEPLOYMENT_TARGET=10.14 \
  -DCMAKE_PREFIX_PATH="$MOJAVE_DEPS" \
  -DCMAKE_INSTALL_PREFIX="$root/install-mojave" \
  -DCMAKE_BUILD_TYPE=Release \
  -DDT_EXPERIMENTAL_MOJAVE=ON \
  -DBINARY_PACKAGE_BUILD=ON \
  -DUSE_OPENCL=ON -DUSE_OPENMP=ON \
  "$@" 2>&1 | tee "$root/mojave-configure.log"
cmake --build "$root/build-mojave" --parallel 2 2>&1 | tee "$root/mojave-build.log"
cmake --install "$root/build-mojave" 2>&1 | tee "$root/mojave-install.log"
bash "$root/tools/mojave/audit-binaries.sh" "$root/install-mojave" 2>&1 | tee "$root/mojave-audit.log"
