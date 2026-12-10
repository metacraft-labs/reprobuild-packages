## requests from the official PyPI wheel, unpacked without pip.
##
## requests is the HTTP library HTTPie sends every request through. It is
## vendored here for `httpie`: the catalog has no from-source requests yet,
## and building its sdist needs setuptools (the catalog's could build its
## sdist; the from-source recipe that replaces this one should). Upstream's
## universal wheel (`py3-none-any`, pure Python) is therefore the
## realization, with no interface module of its own; a from-source recipe
## should replace it.
##
## Source: `requests-2.34.2-py3-none-any.whl`, the newest release on PyPI.
## Its SHA-256 is the digest PyPI publishes for the file, and it matches
## the bytes downloaded from it.
## Verification: built in the cloud sandbox (V2), 2026-12-10, with `repro
## build --tool-provisioning=path` (reprobuild 053c9e1a) on x86_64 Linux and
## Python 3.13.12: 128 s on 4 vCPU, most of it compiling the recipe; `python3`
## imports requests 2.34.2 from the module root `python-requests` prints, with
## the module roots of the four packages it imports beside it.
##
## A wheel is a zip archive, so the fetch keeps the file whole (`dataFile`)
## and the build unpacks it with the interpreter's own `zipfile` module, as
## `python-msgspec` does. The module root `python-requests` prints holds
## the package and its `.dist-info` metadata.
##
## Prior art: Nixpkgs `python3Packages.requests` (2.34.2 from GitHub,
## setuptools; dependencies certifi, charset-normalizer, idna and urllib3;
## optional `socks = [ pysocks ]`) and Spack `py-requests` (2.34.2,
## setuptools; variant `socks`, off by default, adds `py-pysocks`). The
## `socks` extra is a separate module here, `python-pysocks`; HTTPie
## bundles it (its own `socks` option).

import repro_project_dsl

const
  RequestsVersion* = "2.34.2"
  RequestsWheelUrl* =
    "https://files.pythonhosted.org/packages/a0/f4/c67b0b3f1b9245e8d266f0f112c500d50e5b4e83cb6f3b71b6528104182a/requests-2.34.2-py3-none-any.whl"
  RequestsWheelSha256* =
    "2a0d60c172f83ac6ab31e4554906c0f3b3588d37b5cb939b1c061f4907e278e0"

package pythonRequestsSource:
  versions:
    "2.34.2":
      sourceRevision = RequestsVersion
      sourceUrl = RequestsWheelUrl
      sourceRepository = "https://github.com/psf/requests"

  fetch:
    url: RequestsWheelUrl
    sha256: RequestsWheelSha256
    dataFile: true

  nativeBuildDeps:
    ## Unpacks the wheel; nothing is compiled or imported.
    "python3 >=3.9"
    "sh"
    "mkdir"
    "rm"
    "chmod"

  executable `python-requests`:
    build:
      shell "rm -rf $out/share/python-modules && mkdir -p $out/bin $out/share/python-modules"
      shell "python3 -m zipfile -e $extracted/source $out/share/python-modules"
      shell "test -f $out/share/python-modules/requests/__init__.py && " &
        "test -f $out/share/python-modules/requests-2.34.2.dist-info/METADATA"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-requests"
      shell "chmod +x $out/bin/python-requests"

  runtimeDeps:
    ## The modules it imports, each a catalog package of its own.
    "python-urllib3"
    "python-idna"
    "python-certifi"
    "python-charset-normalizer"
