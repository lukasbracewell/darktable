"""Adapt the pinned RawSpeed deployment guard, without changing its decoder."""
import pathlib
import re
import sys

path = pathlib.Path(sys.argv[1]) / "cmake/compiler-versions.cmake"
source = path.read_text()
marker = "NOT DT_EXPERIMENTAL_MOJAVE AND CMAKE_OSX_DEPLOYMENT_TARGET"
if marker in source:
    print("RawSpeed deployment guard already adapted")
    sys.exit(0)
pattern = r"if\(CMAKE_OSX_DEPLOYMENT_TARGET AND CMAKE_OSX_DEPLOYMENT_TARGET VERSION_LESS [0-9.]+\)"
matches = list(re.finditer(pattern, source))
if len(matches) != 1:
    sys.exit("RawSpeed deployment guard differs from expected source; manual audit required")
match = matches[0]
replacement = match.group().replace("if(", "if(NOT DT_EXPERIMENTAL_MOJAVE AND ", 1)
path.write_text(source[:match.start()] + replacement + source[match.end():])
print("Adapted RawSpeed deployment guard:", path)
