## certifi from the official PyPI wheel, unpacked without pip.
##
## certifi carries the Mozilla CA bundle requests verifies TLS servers
## against by default. It is vendored here for `httpie`: the catalog has no
## from-source certifi yet, and building its sdist needs setuptools (the
## catalog's could build its sdist; the from-source recipe that replaces
## this one should). Upstream's universal wheel (`py3-none-any`, pure
## Python) is therefore the realization, with no interface module of its
## own; a from-source recipe should replace it.
##
## Source: `certifi-2026.11.20-py3-none-any.whl`, the newest release on
## PyPI. Its SHA-256 is the digest PyPI publishes for the file, and it
## matches the bytes downloaded from it.
## Verification: built in the cloud sandbox (V2), 2026-12-10, with `repro
## build --tool-provisioning=path` (reprobuild 053c9e1a) on x86_64 Linux and
## Python 3.13.12: 124 s on 4 vCPU, most of it compiling the recipe; `python3`
## imports certifi 2026.11.20 from the module root `python-certifi` prints.
##
## A wheel is a zip archive, so the fetch keeps the file whole (`dataFile`)
## and the build unpacks it with the interpreter's own `zipfile` module, as
## `python-msgspec` does. The module root `python-certifi` prints holds the
## package and its `.dist-info` metadata.
##
## Prior art: Nixpkgs `python3Packages.certifi` (2026.10.23, setuptools)
## patches `certifi/core.py` to honour `NIX_SSL_CERT_FILE` and replaces
## `cacert.pem` with the system bundle; Spack `py-certifi` (2026.10.19,
## setuptools) keeps upstream's bundle. This wheel keeps upstream's bundle
## unpatched, as Spack does; requests users can point `REQUESTS_CA_BUNDLE`
## at another bundle.

import repro_project_dsl

const
  CertifiVersion* = "2026.11.20"
  CertifiWheelUrl* =
    "https://files.pythonhosted.org/packages/6d/39/5eec3296860b94ac20bb8ed807725b88f6adfab3f343df592afd975f5f86/certifi-2026.11.20-py3-none-any.whl"
  CertifiWheelSha256* =
    "7422df25243767b9877031a2248cb14d09ddac9beee846f4cef3d5c9191d488f"

package pythonCertifiSource:
  versions:
    "2026.11.20":
      sourceRevision = CertifiVersion
      sourceUrl = CertifiWheelUrl
      sourceRepository = "https://github.com/certifi/python-certifi"

  fetch:
    url: CertifiWheelUrl
    sha256: CertifiWheelSha256
    dataFile: true

  nativeBuildDeps:
    ## Unpacks the wheel; nothing is compiled or imported.
    "python3 >=3.9"
    "sh"
    "mkdir"
    "rm"
    "chmod"

  executable `python-certifi`:
    build:
      shell "rm -rf $out/share/python-modules && mkdir -p $out/bin $out/share/python-modules"
      shell "python3 -m zipfile -e $extracted/source $out/share/python-modules"
      shell "test -f $out/share/python-modules/certifi/cacert.pem && " &
        "test -f $out/share/python-modules/certifi-2026.11.20.dist-info/METADATA"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-certifi"
      shell "chmod +x $out/bin/python-certifi"

  runtimeDeps:
    ## No imports outside the standard library; the consumer supplies the
    ## interpreter.
    discard
