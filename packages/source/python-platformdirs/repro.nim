## platformdirs Python module sourced from the official PyPI release.
##
## mkdocs-get-deps keeps its download cache in the per-user cache directory
## platformdirs computes. The sdist's `src/platformdirs` tree is copied as-is,
## without pip; it includes the `version.py` the release generated, so no
## version-control metadata is needed. Needs Python 3.11 or newer.
##
## The sha256 is the digest PyPI publishes for this sdist; it matched the bytes
## downloaded on 2026-12-10. Built in the cloud sandbox (V2) on 2026-12-10: a
## `repro build` of this recipe with `--tool-provisioning=path`, then an import
## of its modules from the root its command prints.
##
## Prior art: nixpkgs
## `pkgs/development/python-modules/platformdirs/default.nix` at afcc6a9
## (4.11.3) and Spack's
## `repos/spack_repo/builtin/packages/py_platformdirs/package.py` at 6421b5b
## (4.14.0) have no run-time dependencies, as here; neither has 4.14.10 yet.
## Spack's `wheel` variant only installs from a wheel to bootstrap Spack
## itself, so it is not mirrored.

import repro_project_dsl

package pythonPlatformdirsSource:
  versions:
    "4.14.10":
      sourceRevision = "4.14.10"
      sourceUrl = "https://files.pythonhosted.org/packages/d5/be/01f40680d6981259c43e296bcd52145da40fdeca1899878df8c744165430/platformdirs-4.14.10.tar.gz"
      sourceRepository = "https://github.com/tox-dev/platformdirs"

  fetch:
    url: "https://files.pythonhosted.org/packages/d5/be/01f40680d6981259c43e296bcd52145da40fdeca1899878df8c744165430/platformdirs-4.14.10.tar.gz"
    sha256: "4c3da89ceb5c706064290a7c1e38bda618f8efeeecb10b738312a35ed6d9e2f0"
    extractStrip: 1

  nativeBuildDeps:
    # The shell helpers the actions below run; nothing is compiled.
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable `python-platformdirs`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules"
      shell "cp -a $extracted/src/platformdirs $out/share/python-modules/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-platformdirs"
      shell "chmod +x $out/bin/python-platformdirs"

  runtimeDeps:
    discard
