## urllib3 from the official PyPI wheel, unpacked without pip.
##
## urllib3 is the connection-pooling HTTP client underneath requests. It is
## vendored here for `httpie`: the catalog has no from-source urllib3 yet,
## and building its sdist needs hatchling and hatch-vcs. Upstream's
## universal wheel (`py3-none-any`, pure Python) is therefore the
## realization, with no interface module of its own; a from-source recipe
## should replace it.
##
## Source: `urllib3-2.8.0-py3-none-any.whl`, the newest release on PyPI.
## Its SHA-256 is the digest PyPI publishes for the file, and it matches
## the bytes downloaded from it.
## Verification: built in the cloud sandbox (V2), 2026-12-10, with `repro
## build --tool-provisioning=path` (reprobuild 053c9e1a) on x86_64 Linux and
## Python 3.13.12: 134 s on 4 vCPU, most of it compiling the recipe; `python3`
## imports urllib3 2.8.0 from the module root `python-urllib3` prints.
##
## A wheel is a zip archive, so the fetch keeps the file whole (`dataFile`)
## and the build unpacks it with the interpreter's own `zipfile` module, as
## `python-msgspec` does. The module root `python-urllib3` prints holds the
## package and its `.dist-info` metadata.
##
## Prior art: Nixpkgs `python3Packages.urllib3` (2.7.0 from GitHub,
## hatchling and hatch-vcs; optional brotli, h2, socks and zstd) and Spack
## `py-urllib3` (2.8.0, hatchling; variants `brotli` and `socks`, both off
## by default). This wheel has every optional dependency off, as both
## defaults are; SOCKS comes from `python-pysocks` when a consumer bundles
## it.

import repro_project_dsl

const
  Urllib3Version* = "2.8.0"
  Urllib3WheelUrl* =
    "https://files.pythonhosted.org/packages/92/9d/c4e665119135114480843e7ab388fa94d8480650450e6f8e26b70d323a4c/urllib3-2.8.0-py3-none-any.whl"
  Urllib3WheelSha256* =
    "0cf3cae568d36aa9576b28dfb35f11328f1cb974ca7647d9475ebb86c75ac6e3"

package pythonUrllib3Source:
  versions:
    "2.8.0":
      sourceRevision = Urllib3Version
      sourceUrl = Urllib3WheelUrl
      sourceRepository = "https://github.com/urllib3/urllib3"

  fetch:
    url: Urllib3WheelUrl
    sha256: Urllib3WheelSha256
    dataFile: true

  nativeBuildDeps:
    ## Unpacks the wheel; nothing is compiled or imported.
    "python3 >=3.9"
    "sh"
    "mkdir"
    "rm"
    "chmod"

  executable `python-urllib3`:
    build:
      shell "rm -rf $out/share/python-modules && mkdir -p $out/bin $out/share/python-modules"
      shell "python3 -m zipfile -e $extracted/source $out/share/python-modules"
      shell "test -f $out/share/python-modules/urllib3/__init__.py && " &
        "test -f $out/share/python-modules/urllib3-2.8.0.dist-info/METADATA"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-urllib3"
      shell "chmod +x $out/bin/python-urllib3"

  runtimeDeps:
    ## No imports outside the standard library; the consumer supplies the
    ## interpreter.
    discard
