## python-dateutil, extensions to the standard `datetime` module, from the
## official PyPI sdist.
##
## sqlite-utils parses dates with `dateutil.parser` (its `r.parsedate` and
## `r.parsedatetime` conversion recipes). The package is pure Python and
## imports `six`. It carries its own copy of the IANA time zone database,
## `zoneinfo/dateutil-zoneinfo.tar.gz`, which `dateutil.zoneinfo` reads, so
## it needs no time zone package at run time. Like the catalog's other
## pure-Python modules, the sdist's `src/dateutil` package is copied as-is,
## including that archive and the `_version.py` the release generated,
## without running the setuptools build, and the module root is published
## through a `python-dateutil` command. The sdist's `PKG-INFO` is installed
## as the distribution's `METADATA`, so `importlib.metadata` sees the package
## the way a wheel install shows it.
##
## 2.9.0.post0 is the release Nixpkgs builds sqlite-utils against. The 3.x
## and 4.x series replace the bundled zone database with a dependency on the
## PyPI `tzdata` package, which this catalog does not provide.
##
## The SHA-256 is the digest PyPI publishes for the sdist; it matches the
## bytes downloaded on 2026-12-10. Built in the cloud sandbox (V2).

import repro_project_dsl

const
  DateutilVersion* = "2.9.0.post0"
  DateutilSourceUrl* =
    "https://files.pythonhosted.org/packages/66/c0/0c8b6ad9f17a802ee498c46e004a0eb49bc148f2fd230864601a86dcf6db/python-dateutil-2.9.0.post0.tar.gz"
  DateutilSourceHash* =
    "37dd54208da7e1cd875388217d5e00ebd4179249f90fb72437e91a35459a0ad3"
  DateutilSourceRepository* = "https://github.com/dateutil/dateutil"
  DateutilDistInfo* = "python_dateutil-" & DateutilVersion & ".dist-info"

package pythonDateutilSource:
  versions:
    "2.9.0.post0":
      sourceRevision = DateutilVersion
      sourceUrl = DateutilSourceUrl
      sourceRepository = DateutilSourceRepository

  fetch:
    url: DateutilSourceUrl
    sha256: DateutilSourceHash
    extractStrip: 1

  nativeBuildDeps:
    discard

  executable `python-dateutil`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules/" & DateutilDistInfo
      shell "cp -a $extracted/src/dateutil $out/share/python-modules/"
      shell "cp $extracted/PKG-INFO $out/share/python-modules/" & DateutilDistInfo & "/METADATA"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-dateutil"
      shell "chmod +x $out/bin/python-dateutil"

  runtimeDeps:
    "python-six"
