## `six`, the Python 2/3 compatibility module, from its PyPI sdist.
##
## A runtime dependency of `trash-cli`, which imports it throughout. The
## package is one pure-Python file. It is copied into a module root and the
## package's command prints that root, the convention the catalog's other
## Python modules (`python-jinja2`, `python-setuptools`) follow, so a
## consumer copies or puts it on `PYTHONPATH` without running pip.
##
## 1.17.0, the latest release. The SHA-256 is the one PyPI publishes for the
## sdist. Nixpkgs builds `python3Packages.six` from the same sdist; Spack's
## `py-six` likewise. Built in the cloud sandbox (V2): a path-mode
## `repro build` on 2026-12-10, smoke-tested by importing `six` (1.17.0) from
## the root the command prints.

import repro_project_dsl

const
  SixVersion* = "1.17.0"
  SixSourceUrl* =
    "https://files.pythonhosted.org/packages/source/s/six/six-" &
    SixVersion & ".tar.gz"
  SixSourceSha256* =
    "ff70335d468e7eb6ec65b95b99d3a2836546063f63acc5171de367e834932a81"

package pythonSixSource:
  versions:
    "1.17.0":
      sourceRevision = SixVersion
      sourceUrl = SixSourceUrl
      sourceRepository = "https://github.com/benjaminp/six"

  fetch:
    url: SixSourceUrl
    sha256: SixSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "mkdir"
    "cp"
    "chmod"
    # The fetch: download, verify, unpack.
    "curl"
    "tar"
    "gzip"
    "sha256sum"
    "mv"
    "rm"

  executable `python-six`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules"
      shell "cp $extracted/six.py $out/share/python-modules/"
      shell "printf '#!/bin/sh\\nMODULE_BIN_DIR=${0%%/*}\\n" &
        "[ \"$MODULE_BIN_DIR\" = \"$0\" ] && MODULE_BIN_DIR=.\\n" &
        "CDPATH= cd -- \"$MODULE_BIN_DIR/../share/python-modules\" && pwd\\n' " &
        "> $out/bin/python-six"
      shell "chmod +x $out/bin/python-six"

  runtimeDeps:
    "python3 >=3.8"
