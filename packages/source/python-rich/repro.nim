## rich from the official PyPI wheel, unpacked without pip.
##
## rich renders HTTPie's help, progress bars and error messages in the
## terminal. It is vendored here for `httpie`: the catalog has no
## from-source rich yet, and building its sdist needs poetry-core.
## Upstream's universal wheel (`py3-none-any`, pure Python) is therefore
## the realization, with no interface module of its own; a from-source
## recipe should replace it.
##
## Source: `rich-15.0.0-py3-none-any.whl`, the newest release on PyPI. Its
## SHA-256 is the digest PyPI publishes for the file, and it matches the
## bytes downloaded from it.
## Verification: built in the cloud sandbox (V2), 2026-12-10, with `repro
## build --tool-provisioning=path` (reprobuild 053c9e1a) on x86_64 Linux and
## Python 3.13.12: 129 s on 4 vCPU, most of it compiling the recipe; `python3`
## renders Markdown with rich from the module root `python-rich` prints, with
## markdown-it-py, mdurl and Pygments beside it.
##
## A wheel is a zip archive, so the fetch keeps the file whole (`dataFile`)
## and the build unpacks it with the interpreter's own `zipfile` module, as
## `python-msgspec` does. The module root `python-rich` prints holds the
## package and its `.dist-info` metadata.
##
## Prior art: Nixpkgs `python3Packages.rich` (15.0.0 from GitHub,
## poetry-core; dependencies markdown-it-py and pygments; optional
## `jupyter`) and Spack `py-rich` (15.0.0, poetry-core). Nixpkgs' one patch
## moves rich's lock file, its pygments constraint and a test fixture to
## Pygments 2.21.0; it changes nothing that runs, so this wheel works with
## `python-pygments` 2.21.0 as it is. The `jupyter` extra is not included.

import repro_project_dsl

const
  RichVersion* = "15.0.0"
  RichWheelUrl* =
    "https://files.pythonhosted.org/packages/82/3b/64d4899d73f91ba49a8c18a8ff3f0ea8f1c1d75481760df8c68ef5235bf5/rich-15.0.0-py3-none-any.whl"
  RichWheelSha256* =
    "33bd4ef74232fb73fe9279a257718407f169c09b78a87ad3d296f548e27de0bb"

package pythonRichSource:
  versions:
    "15.0.0":
      sourceRevision = RichVersion
      sourceUrl = RichWheelUrl
      sourceRepository = "https://github.com/Textualize/rich"

  fetch:
    url: RichWheelUrl
    sha256: RichWheelSha256
    dataFile: true

  nativeBuildDeps:
    ## Unpacks the wheel; nothing is compiled or imported.
    "python3 >=3.9"
    "sh"
    "mkdir"
    "rm"
    "chmod"

  executable `python-rich`:
    build:
      shell "rm -rf $out/share/python-modules && mkdir -p $out/bin $out/share/python-modules"
      shell "python3 -m zipfile -e $extracted/source $out/share/python-modules"
      shell "test -f $out/share/python-modules/rich/__init__.py && " &
        "test -f $out/share/python-modules/rich-15.0.0.dist-info/METADATA"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-rich"
      shell "chmod +x $out/bin/python-rich"

  runtimeDeps:
    ## The modules it imports, each a catalog package of its own.
    "python-markdown-it-py"
    "python-pygments"
