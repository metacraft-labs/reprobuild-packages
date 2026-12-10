## mdurl from the official PyPI wheel, unpacked without pip.
##
## mdurl parses and encodes the URLs markdown-it-py finds in Markdown. It
## is vendored here for `httpie`: the catalog has no from-source mdurl yet,
## and building its sdist needs flit_core. Upstream's universal wheel
## (`py3-none-any`, pure Python) is therefore the realization, with no
## interface module of its own; a from-source recipe should replace it.
##
## Source: `mdurl-0.1.2-py3-none-any.whl`, the newest release on PyPI. Its
## SHA-256 is the digest PyPI publishes for the file, and it matches the
## bytes downloaded from it.
## Verification: built in the cloud sandbox (V2), 2026-12-10, with `repro
## build --tool-provisioning=path` (reprobuild 053c9e1a) on x86_64 Linux and
## Python 3.13.12: 135 s on 4 vCPU, most of it compiling the recipe; `python3`
## imports mdurl 0.1.2 from the module root `python-mdurl` prints.
##
## A wheel is a zip archive, so the fetch keeps the file whole (`dataFile`)
## and the build unpacks it with the interpreter's own `zipfile` module, as
## `python-msgspec` does. The module root `python-mdurl` prints holds the
## package and its `.dist-info` metadata.
##
## Prior art: Nixpkgs `python3Packages.mdurl` (0.1.2 from GitHub,
## flit-core) and Spack `py-mdurl` (0.1.2, flit-core); neither has options.

import repro_project_dsl

const
  MdurlVersion* = "0.1.2"
  MdurlWheelUrl* =
    "https://files.pythonhosted.org/packages/b3/38/89ba8ad64ae25be8de66a6d463314cf1eb366222074cfda9ee839c56a4b4/mdurl-0.1.2-py3-none-any.whl"
  MdurlWheelSha256* =
    "84008a41e51615a49fc9966191ff91509e3c40b939176e643fd50a5c2196b8f8"

package pythonMdurlSource:
  versions:
    "0.1.2":
      sourceRevision = MdurlVersion
      sourceUrl = MdurlWheelUrl
      sourceRepository = "https://github.com/executablebooks/mdurl"

  fetch:
    url: MdurlWheelUrl
    sha256: MdurlWheelSha256
    dataFile: true

  nativeBuildDeps:
    ## Unpacks the wheel; nothing is compiled or imported.
    "python3 >=3.9"
    "sh"
    "mkdir"
    "rm"
    "chmod"

  executable `python-mdurl`:
    build:
      shell "rm -rf $out/share/python-modules && mkdir -p $out/bin $out/share/python-modules"
      shell "python3 -m zipfile -e $extracted/source $out/share/python-modules"
      shell "test -f $out/share/python-modules/mdurl/__init__.py && " &
        "test -f $out/share/python-modules/mdurl-0.1.2.dist-info/METADATA"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-mdurl"
      shell "chmod +x $out/bin/python-mdurl"

  runtimeDeps:
    ## No imports outside the standard library; the consumer supplies the
    ## interpreter.
    discard
