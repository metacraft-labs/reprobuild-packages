## Click Python module sourced from the official PyPI release.
##
## MkDocs builds its command line with Click. The sdist's `src/click` tree is
## copied as-is, without pip. Click 8.5 needs Python 3.10 or newer and, on
## Linux, no other module: its only requirement, colorama, applies to Windows
## consoles.
##
## The sha256 is the digest PyPI publishes for this sdist; it matched the bytes
## downloaded on 2026-12-10. Built in the cloud sandbox (V2) on 2026-12-10: a
## `repro build` of this recipe with `--tool-provisioning=path`, then an import
## of its modules from the root its command prints.
##
## Prior art: nixpkgs `pkgs/development/python-modules/click/default.nix` at
## afcc6a9 and Spack's `repos/spack_repo/builtin/packages/py_click/package.py`
## at 6421b5b both package 8.5.1 (Spack records the digest pinned here) with no
## run-time dependencies and no options; this recipe follows them.

import repro_project_dsl

package pythonClickSource:
  versions:
    "8.5.1":
      sourceRevision = "8.5.1"
      sourceUrl = "https://files.pythonhosted.org/packages/45/37/edbf1b0707709013c0cf2e8317e03d97ed29bf4cac709fe328904ae92a38/click-8.5.1.tar.gz"
      sourceRepository = "https://github.com/pallets/click"

  fetch:
    url: "https://files.pythonhosted.org/packages/45/37/edbf1b0707709013c0cf2e8317e03d97ed29bf4cac709fe328904ae92a38/click-8.5.1.tar.gz"
    sha256: "9bbfada76703fd1d784b83eea012e3e8c6a001a876543ef104fa56aaaeb072b4"
    extractStrip: 1

  nativeBuildDeps:
    # The shell helpers the actions below run; nothing is compiled.
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable `python-click`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules"
      shell "cp -a $extracted/src/click $out/share/python-modules/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-click"
      shell "chmod +x $out/bin/python-click"

  runtimeDeps:
    discard
