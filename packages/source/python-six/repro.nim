## six, the Python 2 and 3 compatibility module, from the official PyPI
## sdist.
##
## python-dateutil 2.9 imports it. The distribution is one pure-Python
## module, `six.py`, with no dependencies. Like the catalog's other
## pure-Python modules, the module is copied from the sdist as-is, without
## running `setup.py`, and the module root is published through a
## `python-six` command. The sdist's `PKG-INFO` is installed as the
## distribution's `METADATA`, so `importlib.metadata` sees the module the way
## a wheel install shows it.
##
## The SHA-256 is the digest PyPI publishes for the sdist; it matches the
## bytes downloaded on 2026-12-10. Built in the cloud sandbox (V2).

import repro_project_dsl

const
  SixVersion* = "1.17.0"
  SixSourceUrl* =
    "https://files.pythonhosted.org/packages/94/e7/b2c673351809dca68a0e064b6af791aa332cf192da575fd474ed7d6f16a2/six-1.17.0.tar.gz"
  SixSourceHash* =
    "ff70335d468e7eb6ec65b95b99d3a2836546063f63acc5171de367e834932a81"
  SixSourceRepository* = "https://github.com/benjaminp/six"
  SixDistInfo* = "six-" & SixVersion & ".dist-info"

package pythonSixSource:
  versions:
    "1.17.0":
      sourceRevision = SixVersion
      sourceUrl = SixSourceUrl
      sourceRepository = SixSourceRepository

  fetch:
    url: SixSourceUrl
    sha256: SixSourceHash
    extractStrip: 1

  nativeBuildDeps:
    discard

  executable `python-six`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules/" & SixDistInfo
      shell "cp -a $extracted/six.py $out/share/python-modules/"
      shell "cp $extracted/PKG-INFO $out/share/python-modules/" & SixDistInfo & "/METADATA"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-six"
      shell "chmod +x $out/bin/python-six"

  runtimeDeps:
    discard
