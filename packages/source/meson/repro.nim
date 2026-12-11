## Meson 1.6.1 built from its upstream source tarball.
##
## Meson is a pure-Python build tool. Installation copies the upstream
## ``mesonbuild`` package into the output and writes a relocatable launcher;
## no native compiler or Python packaging frontend is required.
##
## The launcher runs upstream's ``meson.py`` by path, with ``python3 -P``.
## Python puts a script's own directory, here inside the package, first on
## ``sys.path``. ``python3 -m mesonbuild.mesonmain`` would put the directory
## Meson is started from there instead, so a ``random.py``, a ``tempfile.py``
## or a ``mesonbuild`` directory there would be imported in place of the
## standard library's or Meson's own.
##
## Meson also re-runs the command it was started with: from ``build.ninja``
## in the build directory (regeneration, ``meson test``, ``meson install``,
## its ``--internal`` helpers), and through ``sudo`` to install as root.
## Started by path, those re-runs keep the build directory off ``sys.path``
## as well, and find ``mesonbuild`` beside ``meson.py`` without the
## launcher's ``PYTHONPATH``, which a bare ``ninja`` or ``sudo`` drops.
## ``-P``, the catalog's rule for Python launchers, arrived in Python 3.11,
## so both python3 requirements are 3.11, above upstream's own 3.7 floor.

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
      shell "cp -r $extracted/mesonbuild $extracted/meson.py $out/share/meson/"
      shell "printf '#!/bin/sh\\nMESON_BIN_DIR=${0%%/*}\\n[ \"$MESON_BIN_DIR\" = \"$0\" ] && MESON_BIN_DIR=.\\nMESON_ROOT=$(CDPATH= cd -- \"$MESON_BIN_DIR/../share/meson\" && pwd)\\nPYTHONPATH=\"$MESON_ROOT${PYTHONPATH:+:$PYTHONPATH}\" exec python3 -P \"$MESON_ROOT/meson.py\" \"$@\"\\n' > $out/bin/meson"
      shell "chmod +x $out/bin/meson"

  runtimeDeps:
    "python3 >=3.11"
