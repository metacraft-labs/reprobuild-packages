## `psutil`, the process and system utilities module, from its PyPI sdist.
##
## A runtime dependency of `trash-cli`, which lists mount points through
## `psutil.disk_partitions()` to find each volume's trash directory. psutil is
## a C extension: `setup.py build_ext --inplace` compiles `_psutil_linux` and
## `_psutil_posix` (Linux sources only) against the build interpreter's
## headers, the compiled package is copied into a module root, and the
## package's command prints that root, as the catalog's other Python modules
## do. The extension's file name carries the interpreter's ABI tag, so the
## module root is for the `python3` it was built with.
##
## 7.2.2, the latest release. The SHA-256 is the one PyPI publishes for the
## sdist; it matched the bytes downloaded on 2026-12-10. Nixpkgs builds
## `python3Packages.psutil` from the same sdist with setuptools and no
## options; Spack's `py-psutil` likewise (its only variant-free build deps
## are a C compiler and setuptools). Built in the cloud sandbox (V2): a
## path-mode `repro build` on 2026-12-10 with `python-setuptools` from its
## recipe, smoke-tested by importing `psutil` (7.2.2) from the printed root.

import repro_project_dsl

const
  PsutilVersion* = "7.2.2"
  PsutilSourceUrl* =
    "https://files.pythonhosted.org/packages/source/p/psutil/psutil-" &
    PsutilVersion & ".tar.gz"
  PsutilSourceSha256* =
    "0746f5f8d406af344fd547f1c8daa5f5c33dbc293bb8d6a16d80b4bb88f59372"

package pythonPsutilSource:
  versions:
    "7.2.2":
      sourceRevision = "release-" & PsutilVersion
      sourceUrl = PsutilSourceUrl
      sourceRepository = "https://github.com/giampaolo/psutil"

  fetch:
    url: PsutilSourceUrl
    sha256: PsutilSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "python3 >=3.8"
    # setup.py imports setuptools; the catalog's module prints its root.
    "python-setuptools"
    "gcc >=11"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"
    # The fetch: download, verify, unpack.
    "curl"
    "tar"
    "gzip"
    "sha256sum"
    "mv"

  executable `python-psutil`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules"
      # Compile in a scratch copy: the extracted tree stays read-only.
      shell "rm -rf $out/.psutil-build && cp -r $extracted $out/.psutil-build"
      shell "cd $out/.psutil-build && " &
        "PYTHONPATH=\"$(python-setuptools)${PYTHONPATH:+:$PYTHONPATH}\" " &
        "python3 setup.py build_ext --inplace"
      shell "cp -r $out/.psutil-build/psutil $out/share/python-modules/ && " &
        "rm -rf $out/share/python-modules/psutil/tests $out/.psutil-build"
      shell "printf '#!/bin/sh\\nMODULE_BIN_DIR=${0%%/*}\\n" &
        "[ \"$MODULE_BIN_DIR\" = \"$0\" ] && MODULE_BIN_DIR=.\\n" &
        "CDPATH= cd -- \"$MODULE_BIN_DIR/../share/python-modules\" && pwd\\n' " &
        "> $out/bin/python-psutil"
      shell "chmod +x $out/bin/python-psutil"

  runtimeDeps:
    "python3 >=3.8"
