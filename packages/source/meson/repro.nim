## Meson 1.6.1 built from its upstream source tarball.
##
## Meson is a pure-Python build tool. Installation copies the upstream
## ``mesonbuild`` package into the output and writes a launcher; no native
## compiler or Python packaging frontend is required.
##
## The launcher names Meson's root by the absolute path the build installs it
## to. When that directory is gone (the output was moved), it resolves its
## own path with ``readlink -f`` and uses the ``share/meson`` beside the
## ``bin`` directory it is installed in, so it also works when reached
## through symbolic links from another directory. It exits with status 127
## when neither holds ``mesonbuild``. ``PYTHONPATH`` is Meson's root followed
## by the caller's non-empty entries; an empty entry (a leading, trailing or
## doubled ``:``) would stand for the working directory. The launcher runs
## ``python3 -P -m``, which keeps the working directory (a source tree, when
## Meson configures one) off ``sys.path``; ``-P`` needs Python 3.11.

import std/[sequtils, strutils]

import repro_project_dsl
import repro_dsl_stdlib/types
import repro_dsl_stdlib/packages/system_tools

const MesonLauncherLines* = [
  ## The lines of ``bin/meson``. ``$out`` is the install path the build
  ## substitutes; the lines hold no single quote, as the install action
  ## quotes each with them.
  "#!/bin/sh",
  "MESON_ROOT=$out/share/meson",
  "if [ ! -d \"$MESON_ROOT/mesonbuild\" ]; then",
  "  MESON_ROOT=",
  "  MESON_SELF=$(readlink -f -- \"$0\" 2>/dev/null) || MESON_SELF=",
  "  case $MESON_SELF in */bin/meson) " &
    "MESON_ROOT=${MESON_SELF%/bin/meson}/share/meson ;; esac",
  "fi",
  "[ -n \"$MESON_ROOT\" ] && [ -d \"$MESON_ROOT/mesonbuild\" ] || exit 127",
  "CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; " &
    "do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)",
  "MESON_PYTHONPATH=$MESON_ROOT$CALLER_PYTHONPATH",
  "case $MESON_PYTHONPATH in \"\"|:*|*:|*::*) exit 127 ;; esac",
  "PYTHONPATH=\"$MESON_PYTHONPATH\" exec python3 -P -m mesonbuild.mesonmain \"$@\"",
]

package mesonSource:
  versions:
    "1.6.1":
      sourceRevision = "1.6.1"
      sourceUrl = "https://github.com/mesonbuild/meson/releases/download/1.6.1/meson-1.6.1.tar.gz"
      sourceRepository = "https://github.com/mesonbuild/meson"

  fetch:
    url: "https://github.com/mesonbuild/meson/releases/download/1.6.1/meson-1.6.1.tar.gz"
    sha256: "1eca49eb6c26d58bbee67fd3337d8ef557c0804e30a6d16bfdf269db997464de"
    extractStrip: 1

  nativeBuildDeps:
    "python3 >=3.11"
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "gzip"
    "cp"
    "chmod"
    "patchelf"

  executable meson:
    build:
      shell "mkdir -p $out/share/meson $out/bin"
      shell "cp -r $extracted/mesonbuild $out/share/meson/"
      shell "printf '%s\\n' " &
        MesonLauncherLines.mapIt("'" & it & "'").join(" ") & " > $out/bin/meson"
      shell "chmod +x $out/bin/meson"

  runtimeDeps:
    "python3 >=3.11"
