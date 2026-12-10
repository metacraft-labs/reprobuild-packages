## dtrx built from its PyPI source release.
##
## dtrx ("Do The Right Extraction") extracts tar, zip, 7z, rar, cpio, deb,
## rpm, gem, cab, lzh and compressed single files with one command, always
## into one new directory, and fixes the permissions it extracts. It is one
## pure Python module; for each format it runs the archiver that handles it
## (`tar`, `unzip`, `7z`, `cpio`, `ar`, `lha`, ...), looked up on PATH when it
## runs.
##
## Source: the 8.7.1 sdist on PyPI. Its SHA-256 is the digest PyPI publishes
## for the file, and the downloaded bytes match it (2026-12-10).
##
## Build: a PEP 517 wheel through setuptools' own backend
## (`setuptools.build_meta`, which `pyproject.toml` names), with the
## catalog's python3, python-setuptools and python-packaging, unpacked into
## `share/dtrx`. The wheel's `dtrx-8.7.1.dist-info` comes with it: dtrx reads
## its version from that metadata and says `DEVELOPMENT` without it.
## `bin/dtrx` is a shell launcher, like the console script an installer
## writes for `dtrx = dtrx.dtrx:main`, that puts `share/dtrx` on PYTHONPATH.
##
## Not built. `repro build packages/source/dtrx --tool-provisioning=path`
## also realizes the runtime archivers, and the catalog's cpio 2.15 recipe
## does not compile with GCC 15: its C23 default rejects cpio's old-style
## `xstat` declarations in `copyout.c` and `copypass.c`.
##
## Prior art: nixpkgs `pkgs/by-name/dt/dtrx/package.nix` (8.7.1, from the
## GitHub tag) builds with setuptools and wraps the executable with a PATH of
## archivers; its `arjSupport`, `unrarSupport` and `unzipSupport` arguments
## (all off by default) add arj, unrar and unzip to that PATH. This recipe
## declares the archivers the catalog builds as runtime dependencies instead,
## and dtrx finds any other archiver on PATH; the catalog has no arj or unrar
## recipe, so there is no switch to mirror. Spack has no dtrx package.

import repro_project_dsl

const
  DtrxVersion* = "8.7.1"
  DtrxSourceUrl* =
    "https://files.pythonhosted.org/packages/12/c2/e678320a0051cbbe5de91d1836998bac858086852a135441d7d0bfddc1c1/dtrx-" &
      DtrxVersion & ".tar.gz"
  DtrxSourceHash* =
    "d3be625ce7860c82d5159a551bbd215eada8a11cf4f82557e4f77eabc0986e43"
  DtrxSourceRepository* = "https://github.com/dtrx-py/dtrx"
  DtrxWheel* = "dtrx-" & DtrxVersion & "-py3-none-any.whl"
  DtrxModuleRoot* = "share/dtrx"
  DtrxRuntimeDeps* = [
    "python3 >=3.10",
    # The archivers this catalog builds. dtrx runs them; it does not link
    # them.
    "tar",
    "gzip",
    "bzip2",
    "xz",
    "zstd",
    "cpio",
    "binutils",
    "lhasa",
  ]

package dtrxSource:
  versions:
    "8.7.1":
      sourceRevision = DtrxVersion
      sourceUrl = DtrxSourceUrl
      sourceRepository = DtrxSourceRepository

  fetch:
    url: DtrxSourceUrl
    sha256: DtrxSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Runs the build backend and unpacks the wheel.
    "python3 >=3.10"
    ## The build backend and its version parsing, as module roots on
    ## PYTHONPATH for the one build step.
    "python-setuptools"
    "python-packaging"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable dtrx:
    build:
      shell "rm -rf $out/.dtrx-build $out/" & DtrxModuleRoot &
        " && mkdir -p $out/.dtrx-build $out/bin $out/" & DtrxModuleRoot
      shell "cp -a $extracted/. $out/.dtrx-build/src/"
      shell "cd $out/.dtrx-build/src && " &
        "PYTHONPATH=\"$(python-setuptools):$(python-packaging)\" " &
        "PYTHONNOUSERSITE=1 PYTHONDONTWRITEBYTECODE=1 " &
        "python3 -c \"import setuptools.build_meta as backend; " &
        "backend.build_wheel('../dist')\""
      shell "python3 -m zipfile -e $out/.dtrx-build/dist/" & DtrxWheel &
        " $out/" & DtrxModuleRoot
      shell "rm -rf $out/.dtrx-build"
      shell "test -f $out/" & DtrxModuleRoot & "/dtrx/dtrx.py && " &
        "test -f $out/" & DtrxModuleRoot & "/dtrx-" & DtrxVersion &
        ".dist-info/METADATA"
      shell "printf '#!/bin/sh\\nDTRX_BIN_DIR=${0%%/*}\\n[ \"$DTRX_BIN_DIR\" = \"$0\" ] && DTRX_BIN_DIR=.\\nDTRX_ROOT=$(CDPATH= cd -- \"$DTRX_BIN_DIR/../" &
        DtrxModuleRoot & "\" && pwd)\\nPYTHONPATH=\"$DTRX_ROOT${PYTHONPATH:+:$PYTHONPATH}\" exec python3 -c \"import sys, dtrx.dtrx as d; sys.argv[0] = d.__package__; d.main()\" \"$@\"\\n' > $out/bin/dtrx"
      shell "chmod +x $out/bin/dtrx"

  runtimeDeps:
    "python3 >=3.10"
    "tar"
    "gzip"
    "bzip2"
    "xz"
    "zstd"
    "cpio"
    "binutils"
    "lhasa"
