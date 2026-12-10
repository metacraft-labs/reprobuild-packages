## python-dateutil module sourced from the official PyPI release.
##
## ghp-import stamps the commits it writes with the local time zone from
## `dateutil.tz`. The sdist's `src/dateutil` tree is copied as-is, without pip;
## it includes the `_version.py` the release generated. Since 4.0 dateutil
## needs Python 3.11 or newer, no longer depends on six and no longer bundles a
## zoneinfo tarball: its one requirement is the `tzdata` package
## (`python-tzdata`), which it reads only for a zone the system's zoneinfo
## directory lacks.
##
## The sha256 is the digest PyPI publishes for this sdist; it matched the bytes
## downloaded on 2026-12-10. Built in the cloud sandbox (V2) on 2026-12-10: a
## `repro build` of this recipe with `--tool-provisioning=path`, then an import
## of its modules from the root its command prints.
##
## Prior art: Spack's
## `repos/spack_repo/builtin/packages/py_python_dateutil/package.py` at 6421b5b
## packages 4.0.0 (the digest pinned here) with py-tzdata as its only run-time
## dependency from 3.0 on, as here. nixpkgs
## `pkgs/development/python-modules/python-dateutil/default.nix` at afcc6a9 is
## still at 2.9.0.post0, which needs six; 4.0 no longer uses six and takes its
## zone data from `tzdata`. Neither has options.

import repro_project_dsl

package pythonDateutilSource:
  versions:
    "4.0.0":
      sourceRevision = "4.0.0"
      sourceUrl = "https://files.pythonhosted.org/packages/18/39/b3927f3616f6223832f9b760e4208e8a7c7e1dea2b4d9ad7d32a5d214c3a/python_dateutil-4.0.0.tar.gz"
      sourceRepository = "https://github.com/dateutil/dateutil"

  fetch:
    url: "https://files.pythonhosted.org/packages/18/39/b3927f3616f6223832f9b760e4208e8a7c7e1dea2b4d9ad7d32a5d214c3a/python_dateutil-4.0.0.tar.gz"
    sha256: "d7295ff14fdc0f92f662100bfb6c551d160ca090f2939f1ec5b9794265c03f06"
    extractStrip: 1

  nativeBuildDeps:
    # The shell helpers the actions below run; nothing is compiled.
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable `python-dateutil`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules"
      shell "cp -a $extracted/src/dateutil $out/share/python-modules/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-dateutil"
      shell "chmod +x $out/bin/python-dateutil"

  runtimeDeps:
    "python-tzdata"
