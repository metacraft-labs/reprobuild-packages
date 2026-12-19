## Meson 1.6.1 built from its upstream source tarball.
##
## Meson is a pure-Python build tool. Installation copies the upstream
## ``mesonbuild`` package into the output and writes a relocatable launcher;
## no native compiler or Python packaging frontend is required.
##
## The launcher resolves its own path with ``readlink -f``, through any
## symbolic links, and runs the ``mesonbuild`` in the ``share/meson`` beside
## the ``bin`` directory it is installed in. It exits with status 127 when
## it was started by a name without a ``/``, when it does not resolve to a
## file named ``bin/meson``, when that root is not an absolute path free of
## ``:``, or when it holds no ``mesonbuild``. ``PYTHONPATH`` is that root
## followed by the caller's non-empty entries. The launcher runs
## ``python3 -P -m``, so it requires Python 3.11 or newer; an older
## interpreter rejects ``-P`` and the launcher exits non-zero.

import std/[sequtils, strutils]

import repro_project_dsl
import repro_dsl_stdlib/types
import repro_dsl_stdlib/packages/system_tools

const MesonLauncherLines* = [
  ## The lines of ``bin/meson``; none holds a single quote, as the install
  ## action quotes each with them.
  "#!/bin/sh",
  "case $0 in */*) ;; *) exit 127 ;; esac",
  "MESON_SELF=$(readlink -f -- \"$0\") || exit 127",
  "[ -f \"$MESON_SELF\" ] || exit 127",
  "case $MESON_SELF in */bin/meson) ;; *) exit 127 ;; esac",
  "MESON_ROOT=${MESON_SELF%/bin/meson}/share/meson",
  "case $MESON_ROOT in *:*) exit 127 ;; /*) ;; *) exit 127 ;; esac",
  "[ -d \"$MESON_ROOT/mesonbuild\" ] || exit 127",
  "[ \"$MESON_ROOT/../../bin/meson\" -ef \"$MESON_SELF\" ] || exit 127",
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
    ## The launcher runs ``python3 -P`` (3.11 or newer) and ``readlink``.
    "python3 >=3.11"
    "readlink"
