## Click, the command-line interface toolkit, from the official PyPI sdist.
##
## sqlite-utils builds its command line on Click. Click is pure Python and
## needs nothing outside the standard library: 8.5 dropped colorama, its only
## dependency, which it used on Windows. Like the catalog's other pure-Python
## modules, the sdist's `src/click` package is copied as-is, without running
## the flit build backend, and the module root is published through a
## `python-click` command.
##
## The sdist's `PKG-INFO` is installed as the distribution's `METADATA` in
## a `.dist-info` directory, so `importlib.metadata` sees Click the way a
## wheel install shows it: `click.__version__` reads the version from there.
##
## The SHA-256 is the digest PyPI publishes for the sdist; it matches the
## bytes downloaded on 2026-12-10. Built in the cloud sandbox (V2).

import repro_project_dsl

const
  ClickVersion* = "8.5.1"
  ClickSourceUrl* =
    "https://files.pythonhosted.org/packages/45/37/edbf1b0707709013c0cf2e8317e03d97ed29bf4cac709fe328904ae92a38/click-8.5.1.tar.gz"
  ClickSourceHash* =
    "9bbfada76703fd1d784b83eea012e3e8c6a001a876543ef104fa56aaaeb072b4"
  ClickSourceRepository* = "https://github.com/pallets/click"
  ClickDistInfo* = "click-" & ClickVersion & ".dist-info"

package pythonClickSource:
  versions:
    "8.5.1":
      sourceRevision = ClickVersion
      sourceUrl = ClickSourceUrl
      sourceRepository = ClickSourceRepository

  fetch:
    url: ClickSourceUrl
    sha256: ClickSourceHash
    extractStrip: 1

  nativeBuildDeps:
    discard

  executable `python-click`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules/" & ClickDistInfo
      shell "cp -a $extracted/src/click $out/share/python-modules/"
      shell "cp $extracted/PKG-INFO $out/share/python-modules/" & ClickDistInfo & "/METADATA"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-click"
      shell "chmod +x $out/bin/python-click"

  runtimeDeps:
    discard
