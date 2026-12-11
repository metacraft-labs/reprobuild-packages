## Meson 1.6.1 built from its upstream source tarball.
##
## Meson is a pure-Python build tool. Installation copies the upstream
## ``mesonbuild`` package into the output and writes a relocatable launcher;
## no native compiler or Python packaging frontend is required.
##
## The launcher runs upstream's ``meson.py`` by path. Python puts a script's
## own directory, here inside the package, first on ``sys.path``.
## ``python3 -m mesonbuild.mesonmain`` would put the directory Meson is
## started from there instead, so a ``random.py``, a ``tempfile.py`` or a
## ``mesonbuild`` directory there would be imported in place of the standard
## library's or Meson's own. The launcher passes no ``-P``, which the catalog
## asks of ``-c`` and ``-m`` launchers: for a script run by path, the flag
## only drops the script's own directory, which is safe and which
## ``meson.py`` adds back itself, and it would need Python 3.11.
##
## Meson also re-runs the command it was started with: from ``build.ninja``
## in the build directory (regeneration, ``meson test``, ``meson install``,
## its ``--internal`` helpers), and through ``sudo`` to install as root.
## Started by path, those re-runs keep the build directory off ``sys.path``
## as well, and find ``mesonbuild`` beside ``meson.py`` without the
## launcher's ``PYTHONPATH``, which a bare ``ninja`` or ``sudo`` drops.

import repro_project_dsl
import repro_dsl_stdlib/types
import repro_dsl_stdlib/packages/system_tools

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
    "python3 >=3.8"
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
      shell "cp -r $extracted/mesonbuild $extracted/meson.py $out/share/meson/"
      ## `meson.py` by path and without `-P`: `sys.path[0]` is then the
      ## script's directory, not the working directory, so the flag would
      ## add nothing (see the header). The caller's PYTHONPATH follows
      ## Meson's root without its empty entries (a leading, trailing or
      ## doubled `:`), each of which would put the working directory on
      ## `sys.path` ahead of the standard library.
      shell "printf '#!/bin/sh\\nMESON_BIN_DIR=${0%%/*}\\n[ \"$MESON_BIN_DIR\" = \"$0\" ] && MESON_BIN_DIR=.\\nMESON_ROOT=$(CDPATH= cd -- \"$MESON_BIN_DIR/../share/meson\" && pwd)\\n" &
        "CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; do [ -z \"$e\" ] || printf \":%%s\" \"$e\"; done)\\n" &
        "PYTHONPATH=\"$MESON_ROOT$CALLER_PYTHONPATH\" exec python3 \"$MESON_ROOT/meson.py\" \"$@\"\\n' > $out/bin/meson"
      shell "chmod +x $out/bin/meson"

  runtimeDeps:
    "python3 >=3.8"
