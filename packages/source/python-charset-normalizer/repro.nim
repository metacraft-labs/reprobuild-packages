## charset-normalizer from the official PyPI wheel, unpacked without pip.
##
## charset-normalizer detects the encoding of undeclared text; requests and
## HTTPie use it to decode bodies. It is vendored here for `httpie`: the
## catalog has no from-source charset-normalizer yet, and building its
## sdist needs setuptools (the catalog's could build its sdist; the
## from-source recipe that replaces this one should). Upstream's universal
## wheel (`py3-none-any`, pure Python) is therefore the realization, with
## no interface module of its own; a from-source recipe should replace it.
##
## Source: `charset_normalizer-3.5.3-py3-none-any.whl`, the newest release
## on PyPI. Its SHA-256 is the digest PyPI publishes for the file, and it
## matches the bytes downloaded from it.
## Verification: built in the cloud sandbox (V2), 2026-12-10, with `repro
## build --tool-provisioning=path` (reprobuild 053c9e1a) on x86_64 Linux and
## Python 3.13.12: 130 s on 4 vCPU, most of it compiling the recipe; `python3`
## imports charset_normalizer 3.5.3 from the module root
## `python-charset-normalizer` prints.
##
## A wheel is a zip archive, so the fetch keeps the file whole (`dataFile`)
## and the build unpacks it with the interpreter's own `zipfile` module, as
## `python-msgspec` does. The module root `python-charset-normalizer`
## prints holds the package and its `.dist-info` metadata.
##
## Prior art: Nixpkgs `python3Packages.charset-normalizer` (3.5.1) compiles
## it with mypyc by default (`withMypyc`), and Spack
## `py-charset-normalizer` (3.5.3, setuptools) does not. This is upstream's
## pure-Python wheel, Spack's build and Nixpkgs' `withMypyc = false`.

import repro_project_dsl

const
  CharsetNormalizerVersion* = "3.5.3"
  CharsetNormalizerWheelUrl* =
    "https://files.pythonhosted.org/packages/d2/0d/07ab8eb9b7015274353eac2add4067bde1ab1b51912bbae505392905eedd/charset_normalizer-3.5.3-py3-none-any.whl"
  CharsetNormalizerWheelSha256* =
    "96e268b0cbda016ac519513294fcd17032264085b600abaac58b93049477e132"

package pythonCharsetNormalizerSource:
  versions:
    "3.5.3":
      sourceRevision = CharsetNormalizerVersion
      sourceUrl = CharsetNormalizerWheelUrl
      sourceRepository = "https://github.com/jawah/charset_normalizer"

  fetch:
    url: CharsetNormalizerWheelUrl
    sha256: CharsetNormalizerWheelSha256
    dataFile: true

  nativeBuildDeps:
    ## Unpacks the wheel; nothing is compiled or imported.
    "python3 >=3.9"
    "sh"
    "mkdir"
    "rm"
    "chmod"

  executable `python-charset-normalizer`:
    build:
      shell "rm -rf $out/share/python-modules && mkdir -p $out/bin $out/share/python-modules"
      shell "python3 -m zipfile -e $extracted/source $out/share/python-modules"
      shell "test -f $out/share/python-modules/charset_normalizer/__init__.py && " &
        "test -f $out/share/python-modules/charset_normalizer-3.5.3.dist-info/METADATA"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-charset-normalizer"
      shell "chmod +x $out/bin/python-charset-normalizer"

  runtimeDeps:
    ## No imports outside the standard library; the consumer supplies the
    ## interpreter.
    discard
