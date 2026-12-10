## Pygments from the official PyPI wheel, unpacked without pip.
##
## Pygments is the syntax highlighter HTTPie colours JSON, XML and HTTP
## messages with. It is vendored here for `httpie`: the catalog has no
## from-source Pygments yet, and building its sdist needs hatchling.
## Upstream's universal wheel (`py3-none-any`, pure Python) is therefore
## the realization, with no interface module of its own; a from-source
## recipe should replace it.
##
## Source: `pygments-2.21.0-py3-none-any.whl`, the newest release on PyPI.
## Its SHA-256 is the digest PyPI publishes for the file, and it matches
## the bytes downloaded from it.
## Verification: built in the cloud sandbox (V2), 2026-12-10, with `repro
## build --tool-provisioning=path` (reprobuild 053c9e1a) on x86_64 Linux and
## Python 3.13.12: 126 s on 4 vCPU, most of it compiling the recipe; `python3`
## imports Pygments 2.21.0 from the module root `python-pygments` prints.
##
## A wheel is a zip archive, so the fetch keeps the file whole (`dataFile`)
## and the build unpacks it with the interpreter's own `zipfile` module, as
## `python-msgspec` does. The module root `python-pygments` prints holds
## the package and its `.dist-info` metadata.
##
## Prior art: Nixpkgs `python3Packages.pygments` (2.21.0 from PyPI,
## hatchling) and Spack `py-pygments` (2.21.0, hatchling); neither has
## options.

import repro_project_dsl

const
  PygmentsVersion* = "2.21.0"
  PygmentsWheelUrl* =
    "https://files.pythonhosted.org/packages/71/46/17f022dd3e953bf20a04a028a21ec746d942f8d2af30fa0f124fa0e6a684/pygments-2.21.0-py3-none-any.whl"
  PygmentsWheelSha256* =
    "2363c69b61c4a97c838da3b130dcd6468f4848992b21a82f2a63ec34377137d9"

package pythonPygmentsSource:
  versions:
    "2.21.0":
      sourceRevision = PygmentsVersion
      sourceUrl = PygmentsWheelUrl
      sourceRepository = "https://github.com/pygments/pygments"

  fetch:
    url: PygmentsWheelUrl
    sha256: PygmentsWheelSha256
    dataFile: true

  nativeBuildDeps:
    ## Unpacks the wheel; nothing is compiled or imported.
    "python3 >=3.9"
    "sh"
    "mkdir"
    "rm"
    "chmod"

  executable `python-pygments`:
    build:
      shell "rm -rf $out/share/python-modules && mkdir -p $out/bin $out/share/python-modules"
      shell "python3 -m zipfile -e $extracted/source $out/share/python-modules"
      shell "test -f $out/share/python-modules/pygments/__init__.py && " &
        "test -f $out/share/python-modules/pygments-2.21.0.dist-info/METADATA"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-pygments"
      shell "chmod +x $out/bin/python-pygments"

  runtimeDeps:
    ## No imports outside the standard library; the consumer supplies the
    ## interpreter.
    discard
