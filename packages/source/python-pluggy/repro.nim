## pluggy, the plugin and hook-calling framework behind pytest, from the
## official PyPI sdist.
##
## sqlite-utils loads its plugins through pluggy. The package is pure Python
## and needs nothing outside the standard library. Like the catalog's other
## pure-Python modules, the sdist's `src/pluggy` package is copied as-is,
## without running the setuptools-scm build, and the module root is published
## through a `python-pluggy` command.
##
## Since 1.7 the sdist ships no generated `_version.py`: `pluggy.__version__`
## asks `importlib.metadata` for the installed distribution's version. The
## sdist's `PKG-INFO` is therefore installed as the distribution's
## `METADATA` in a `.dist-info` directory, which is what a wheel install
## provides.
##
## The SHA-256 is the digest PyPI publishes for the sdist; it matches the
## bytes downloaded on 2026-12-10. Built in the cloud sandbox (V2).

import repro_project_dsl

const
  PluggyVersion* = "1.7.0"
  PluggySourceUrl* =
    "https://files.pythonhosted.org/packages/bf/db/7fc19e6f2dc92a966727031389fc2e08b558f0f25eb7403c1119ad4713cd/pluggy-1.7.0.tar.gz"
  PluggySourceHash* =
    "d1eaa46ebb595891b860ab086b4d09c8588af65ebd4361b8e8f4bb8920b90ba8"
  PluggySourceRepository* = "https://github.com/pytest-dev/pluggy"
  PluggyDistInfo* = "pluggy-" & PluggyVersion & ".dist-info"

package pythonPluggySource:
  versions:
    "1.7.0":
      sourceRevision = PluggyVersion
      sourceUrl = PluggySourceUrl
      sourceRepository = PluggySourceRepository

  fetch:
    url: PluggySourceUrl
    sha256: PluggySourceHash
    extractStrip: 1

  nativeBuildDeps:
    discard

  executable `python-pluggy`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules/" & PluggyDistInfo
      shell "cp -a $extracted/src/pluggy $out/share/python-modules/"
      shell "cp $extracted/PKG-INFO $out/share/python-modules/" & PluggyDistInfo & "/METADATA"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-pluggy"
      shell "chmod +x $out/bin/python-pluggy"

  runtimeDeps:
    discard
