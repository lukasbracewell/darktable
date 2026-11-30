#!/usr/bin/env bash
set -euo pipefail
: "${MOJAVE_DEPS:?Set compatible dependency prefix}"
: "${CC:?Set clang compiler}"
: "${CXX:?Set clang++ compiler}"
export PKG_CONFIG_LIBDIR="$MOJAVE_DEPS/lib/pkgconfig:$MOJAVE_DEPS/share/pkgconfig"
export PKG_CONFIG_PATH=""
for tool in cmake git python3 pkg-config otool lipo xcrun; do
  command -v "$tool" >/dev/null || { echo "Missing tool: $tool"; exit 1; }
done
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cat > "$tmp/test.cc" <<'EOF'
#include <version>
#include <optional>
#include <omp.h>
int main() { std::optional<int> x(omp_get_max_threads()); return *x < 1; }
EOF
"$CXX" -arch x86_64 -mmacosx-version-min=10.14 -std=c++20 -fopenmp "$tmp/test.cc" -o "$tmp/test"
bash "$(dirname "$0")/audit-binaries.sh" "$tmp"
if [[ "$(uname -m)" == x86_64 ]]; then "$tmp/test"; fi
failed=0
for spec in 'glib-2.0 >= 2.56' 'gtk+-3.0 >= 3.24.37' 'sqlite3 >= 3.26' 'libcurl >= 7.56' 'exiv2 >= 0.27.2' 'libxml-2.0 >= 2.6' 'pugixml >= 1.5' 'lcms2' 'lensfun' 'libpng' 'libjpeg' 'libtiff-4' 'json-glib-1.0' 'librsvg-2.0' 'pangocairo'; do
  if pkg-config --exists "$spec"; then echo "OK $spec"; else echo "MISSING $spec"; failed=1; fi
done
exit "$failed"
