## watchdog Python module sourced from the official PyPI release.
##
## `mkdocs serve` watches the documentation tree with watchdog. On Linux its
## observer is the inotify backend, which is pure Python over `ctypes`; the one
## C file in the sdist, `watchdog_fsevents.c`, is the macOS FSEvents extension,
## which upstream's `setup.py` compiles only on macOS. So the sdist's
## `src/watchdog` tree is copied as-is, without pip, and no compiler is
## involved. Needs Python 3.11 or newer.
##
## The sha256 is the digest PyPI publishes for this sdist; it matched the bytes
## downloaded on 2026-12-10. Built in the cloud sandbox (V2) on 2026-12-10: a
## `repro build` of this recipe with `--tool-provisioning=path`, then an import
## of its modules from the root its command prints.
##
## Prior art: nixpkgs `pkgs/development/python-modules/watchdog/default.nix` at
## afcc6a9 (6.0.0) keeps the `watchmedo` extra (PyYAML) optional, and Spack's
## `repos/spack_repo/builtin/packages/py_watchdog/package.py` at 6421b5b
## (2.1.6) has a `watchmedo` variant, off by default; neither has 7.x yet. This
## recipe installs the library without the `watchmedo` command, which matches
## both defaults; the variant is not mirrored as an option.

import repro_project_dsl

package pythonWatchdogSource:
  versions:
    "7.1.1":
      sourceRevision = "7.1.1"
      sourceUrl = "https://files.pythonhosted.org/packages/33/d3/38e18c9559b96fca53df98979e72cafcd498aba41b57f0830fc31008ffc2/watchdog-7.1.1.tar.gz"
      sourceRepository = "https://github.com/gorakhargosh/watchdog"

  fetch:
    url: "https://files.pythonhosted.org/packages/33/d3/38e18c9559b96fca53df98979e72cafcd498aba41b57f0830fc31008ffc2/watchdog-7.1.1.tar.gz"
    sha256: "d7dc3bf0c3417c002ee976e958479c54d8ca18cbb3532fadbe69511fa389da15"
    extractStrip: 1

  nativeBuildDeps:
    # The shell helpers the actions below run; nothing is compiled.
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable `python-watchdog`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules"
      shell "cp -a $extracted/src/watchdog $out/share/python-modules/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-watchdog"
      shell "chmod +x $out/bin/python-watchdog"

  runtimeDeps:
    discard
