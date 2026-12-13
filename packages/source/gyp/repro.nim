## gyp-next, the GYP build-file generator, from its upstream release tag.
##
## The build copies `pylib/gyp` and `pylib/packaging` into `share/gyp` and
## writes `bin/gyp`. The launcher finds that tree from its own resolved
## path (launcher_root.nim), exits 127 without it, sets `PYTHONPATH` to the
## tree alone, and runs `python3 -P`, so the working directory is never on
## the module path; `-P` needs Python 3.11 or newer.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../launcher_root

const GypLauncher* = @["#!/bin/sh"] &
  launcherRootLines("gyp", "GYP_ROOT", "..", "share/gyp/gyp") & @[
    "PYTHONPATH=\"$GYP_ROOT/share/gyp\" exec python3 -P -c " &
      "'import gyp; gyp.script_main()' \"$@\""]
  ## `bin/gyp`: finds the package tree from its own resolved path, refuses
  ## to run without it, and runs with only that tree added to the module
  ## path (`-P` keeps off the working directory `python3 -c` would add).

package gypSource:
  versions:
    "0.21.1":
      sourceRevision = "v0.21.1"
      sourceUrl = "https://github.com/nodejs/gyp-next/archive/refs/tags/v0.21.1.tar.gz"
      sourceRepository = "https://github.com/nodejs/gyp-next"
  fetch:
    url: "https://github.com/nodejs/gyp-next/archive/refs/tags/v0.21.1.tar.gz"
    sha256: "d75d7a8365e823292d94d80ea2178aa37897272af275a71ce32493d931178caf"
    extractStrip: 1
  nativeBuildDeps:
    "python3 >=3.11"
  buildDeps:
    discard
  executable gyp:
    build:
      shell "mkdir -p \"$out/bin\" \"$out/share/gyp\"; cp -a pylib/gyp pylib/packaging \"$out/share/gyp/\"; " &
        writeScriptCommand(GypLauncher, "\"$out/bin/gyp\"") &
        "; chmod +x \"$out/bin/gyp\""
  runtimeDeps:
    ## The launcher runs `python3 -P` (3.11 or newer) and `readlink`.
    "python3 >=3.11"
    "readlink"
