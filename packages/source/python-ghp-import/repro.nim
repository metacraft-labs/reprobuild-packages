## ghp-import Python module sourced from the official PyPI release.
##
## `mkdocs gh-deploy` commits a built site to a `gh-pages` branch with
## ghp-import. The sdist's single module `ghp_import.py` is copied as-is,
## without pip. It imports `dateutil.tz` when it loads, so it requires
## python-dateutil, and it runs `git` when it publishes. Its own `ghp-import`
## console script is not exported: the module is what MkDocs uses.
##
## The sha256 is the digest PyPI publishes for this sdist; it matched the bytes
## downloaded on 2026-12-10. Built in the cloud sandbox (V2) on 2026-12-10: a
## `repro build` of this recipe with `--tool-provisioning=path`, then an import
## of its modules from the root its command prints.
##
## Prior art: nixpkgs `pkgs/development/python-modules/ghp-import/default.nix`
## at afcc6a9 and Spack's
## `repos/spack_repo/builtin/packages/py_ghp_import/package.py` at 6421b5b both
## package 2.1.0 (Spack records the digest pinned here) with python-dateutil as
## the only run-time dependency, as here, and no options.

import repro_project_dsl

package pythonGhpImportSource:
  versions:
    "2.1.0":
      sourceRevision = "2.1.0"
      sourceUrl = "https://files.pythonhosted.org/packages/d9/29/d40217cbe2f6b1359e00c6c307bb3fc876ba74068cbab3dde77f03ca0dc4/ghp-import-2.1.0.tar.gz"
      sourceRepository = "https://github.com/c-w/ghp-import"

  fetch:
    url: "https://files.pythonhosted.org/packages/d9/29/d40217cbe2f6b1359e00c6c307bb3fc876ba74068cbab3dde77f03ca0dc4/ghp-import-2.1.0.tar.gz"
    sha256: "9c535c4c61193c2df8871222567d7fd7e5014d835f97dc7b7439069e2413d343"
    extractStrip: 1

  nativeBuildDeps:
    # The shell helpers the actions below run; nothing is compiled.
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable `python-ghp-import`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules"
      shell "cp -a $extracted/ghp_import.py $out/share/python-modules/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-ghp-import"
      shell "chmod +x $out/bin/python-ghp-import"

  runtimeDeps:
    "python-dateutil"
