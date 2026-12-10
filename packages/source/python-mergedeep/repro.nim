## mergedeep Python module sourced from the official PyPI release.
##
## MkDocs and mkdocs-get-deps merge nested configuration mappings (an
## `INHERIT:` chain, theme defaults) with mergedeep. The sdist's `mergedeep`
## package is copied as-is, without pip; it needs nothing beyond the standard
## library.
##
## The sha256 is the digest PyPI publishes for this sdist; it matched the bytes
## downloaded on 2026-12-10. Built in the cloud sandbox (V2) on 2026-12-10: a
## `repro build` of this recipe with `--tool-provisioning=path`, then an import
## of its modules from the root its command prints.
##
## Prior art: nixpkgs `pkgs/development/python-modules/mergedeep/default.nix`
## at afcc6a9 and Spack's
## `repos/spack_repo/builtin/packages/py_mergedeep/package.py` at 6421b5b both
## package 1.3.4 (Spack records the digest pinned here) with no run-time
## dependencies and no options; this recipe follows them.

import repro_project_dsl

package pythonMergedeepSource:
  versions:
    "1.3.4":
      sourceRevision = "1.3.4"
      sourceUrl = "https://files.pythonhosted.org/packages/3a/41/580bb4006e3ed0361b8151a01d324fb03f420815446c7def45d02f74c270/mergedeep-1.3.4.tar.gz"
      sourceRepository = "https://github.com/clarketm/mergedeep"

  fetch:
    url: "https://files.pythonhosted.org/packages/3a/41/580bb4006e3ed0361b8151a01d324fb03f420815446c7def45d02f74c270/mergedeep-1.3.4.tar.gz"
    sha256: "0096d52e9dad9939c3d975a774666af186eda617e6ca84df4c94dec30004f2a8"
    extractStrip: 1

  nativeBuildDeps:
    # The shell helpers the actions below run; nothing is compiled.
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable `python-mergedeep`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules"
      shell "cp -a $extracted/mergedeep $out/share/python-modules/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-mergedeep"
      shell "chmod +x $out/bin/python-mergedeep"

  runtimeDeps:
    discard
