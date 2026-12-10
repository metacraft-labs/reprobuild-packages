## idna from the official PyPI wheel, unpacked without pip.
##
## idna implements Internationalized Domain Names in Applications (IDNA
## 2008) for requests. It is vendored here for `httpie`: the catalog has no
## from-source idna yet, and building its sdist needs flit_core. Upstream's
## universal wheel (`py3-none-any`, pure Python) is therefore the
## realization, with no interface module of its own; a from-source recipe
## should replace it.
##
## Source: `idna-3.21-py3-none-any.whl`, the newest release on PyPI. Its
## SHA-256 is the digest PyPI publishes for the file, and it matches the
## bytes downloaded from it.
## Verification: built in the cloud sandbox (V2), 2026-12-10, with `repro
## build --tool-provisioning=path` (reprobuild 053c9e1a) on x86_64 Linux and
## Python 3.13.12: 131 s on 4 vCPU, most of it compiling the recipe; `python3`
## imports idna 3.21 from the module root `python-idna` prints.
##
## A wheel is a zip archive, so the fetch keeps the file whole (`dataFile`)
## and the build unpacks it with the interpreter's own `zipfile` module, as
## `python-msgspec` does. The module root `python-idna` prints holds the
## package and its `.dist-info` metadata.
##
## Prior art: Nixpkgs `python3Packages.idna` (3.20 from GitHub, flit-core)
## and Spack `py-idna` (3.20, flit-core); neither has options.

import repro_project_dsl

const
  IdnaVersion* = "3.21"
  IdnaWheelUrl* =
    "https://files.pythonhosted.org/packages/1a/b2/3b613e8a32f9de30d202ae40031f4946248eb716797a3ecb4fc9d9610ef5/idna-3.21-py3-none-any.whl"
  IdnaWheelSha256* =
    "387ab0bbea1ee7a196ea5b24eb007bad0242cc3127fe96713939942bc9e720d7"

package pythonIdnaSource:
  versions:
    "3.21":
      sourceRevision = IdnaVersion
      sourceUrl = IdnaWheelUrl
      sourceRepository = "https://github.com/kjd/idna"

  fetch:
    url: IdnaWheelUrl
    sha256: IdnaWheelSha256
    dataFile: true

  nativeBuildDeps:
    ## Unpacks the wheel; nothing is compiled or imported.
    "python3 >=3.9"
    "sh"
    "mkdir"
    "rm"
    "chmod"

  executable `python-idna`:
    build:
      shell "rm -rf $out/share/python-modules && mkdir -p $out/bin $out/share/python-modules"
      shell "python3 -m zipfile -e $extracted/source $out/share/python-modules"
      shell "test -f $out/share/python-modules/idna/__init__.py && " &
        "test -f $out/share/python-modules/idna-3.21.dist-info/METADATA"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-idna"
      shell "chmod +x $out/bin/python-idna"

  runtimeDeps:
    ## No imports outside the standard library; the consumer supplies the
    ## interpreter.
    discard
