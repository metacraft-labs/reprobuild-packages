## pathspec Python module sourced from the official PyPI release.
##
## MkDocs matches its `exclude_docs`, `draft_docs` and `not_in_nav` settings
## with pathspec's gitignore-style patterns. The sdist's `pathspec` tree is
## copied as-is, without pip. The optional hyperscan and re2 backends are
## separate PyPI distributions and are not part of this package; without them
## pathspec uses its pure-Python regular-expression backend. Needs Python 3.9
## or newer.
##
## The sha256 is the digest PyPI publishes for this sdist; it matched the bytes
## downloaded on 2026-12-10. Built in the cloud sandbox (V2) on 2026-12-10: a
## `repro build` of this recipe with `--tool-provisioning=path`, then an import
## of its modules from the root its command prints.
##
## Prior art: nixpkgs `pkgs/development/python-modules/pathspec/default.nix` at
## afcc6a9 and Spack's
## `repos/spack_repo/builtin/packages/py_pathspec/package.py` at 6421b5b both
## package 1.1.1 (Spack records the digest pinned here) with no run-time
## dependencies and no options; this recipe follows them.

import repro_project_dsl

package pythonPathspecSource:
  versions:
    "1.1.1":
      sourceRevision = "1.1.1"
      sourceUrl = "https://files.pythonhosted.org/packages/5a/82/42f767fc1c1143d6fd36efb827202a2d997a375e160a71eb2888a925aac1/pathspec-1.1.1.tar.gz"
      sourceRepository = "https://github.com/cpburnz/python-pathspec"

  fetch:
    url: "https://files.pythonhosted.org/packages/5a/82/42f767fc1c1143d6fd36efb827202a2d997a375e160a71eb2888a925aac1/pathspec-1.1.1.tar.gz"
    sha256: "17db5ecd524104a120e173814c90367a96a98d07c45b2e10c2f3919fff91bf5a"
    extractStrip: 1

  nativeBuildDeps:
    # The shell helpers the actions below run; nothing is compiled.
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable `python-pathspec`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules"
      shell "cp -a $extracted/pathspec $out/share/python-modules/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-pathspec"
      shell "chmod +x $out/bin/python-pathspec"

  runtimeDeps:
    discard
