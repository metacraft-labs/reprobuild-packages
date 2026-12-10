## psutil, the process and system information module for Python, built from
## its PyPI source release.
##
## ## Source and digest
##
## 7.2.2 (uploaded 2026-01-28, tag `release-7.2.2`) is the latest release.
## The SHA-256 is the digest PyPI publishes for `psutil-7.2.2.tar.gz`. The
## file downloaded on 2026-12-10 matched it (493,740 bytes), and Spack's
## `py-psutil` 7.2.2 pins the same digest.
##
## Built in the cloud sandbox (V2): a path-mode `repro build` on x86_64
## Linux, with the host's Python 3.13 and the catalog's python-setuptools,
## python-packaging and linux-headers built from source. With the published
## module root on `PYTHONPATH`, `import psutil` reported 7.2.2 and read the
## CPU count, memory and process list.
##
## ## Build
##
## On Linux `setup.py` builds one C extension, `psutil._psutil_linux`, from
## 16 C files and links no library. On CPython 3.6 or later with the GIL
## enabled, it builds against the limited API. The file is then
## `_psutil_linux.abi3.so` and loads in any later CPython 3 of that kind.
## The C sources include the kernel's UAPI headers (`<linux/ethtool.h>`,
## `<linux/sockios.h>` and others), hence `linux-headers`.
##
## `setup.py` writes next to its sources, so the build runs `setup.py build`
## on a copy of the sdist inside `$out`. The catalog's packaging and
## setuptools module roots are on `PYTHONPATH`. setuptools uses an
## importable `packaging` in preference to its vendored copy, so the
## catalog's packaging is the one in use. `CC=gcc` makes both `setup.py`'s
## header probe and the extension compile use the declared compiler. Only
## `psutil/` from the build tree is kept: the ten modules and the
## extension, without the C sources. As with the catalog's other Python
## modules, a `python-psutil` command prints the module root.
##
## `setup.py` collects the C sources with an unsorted `glob.glob`, so their
## compile and link order follows directory order. The recipe does not
## patch this, following Nixpkgs and Spack, which build the release
## unmodified. The test suite (`tests/`, which needs pytest and
## pytest-xdist) is not run.
##
## ## Prior art
##
## Nixpkgs `pkgs/development/python-modules/psutil/default.nix`
## (nixos-unstable `f13cc226`): 7.2.2 from the GitHub tag, built with
## setuptools. It has no patches or flags on Linux, and its check phase runs
## part of `tests/test_system.py`. Spack `builtin/packages/py_psutil`
## (spack-packages `6421b5b7`): 7.2.2 with the digest above, build
## dependencies `c` and `py-setuptools@43:`, and no variants. Neither has
## options, so this recipe has none.

import repro_project_dsl

const
  PsutilVersion* = "7.2.2"
  PsutilSourceUrl* =
    "https://files.pythonhosted.org/packages/aa/c6/" &
      "d1ddf4abb55e93cebc4f2ed8b5d6dbad109ecb8d63748dd2b20ab5e57ebe/" &
      "psutil-" & PsutilVersion & ".tar.gz"
  PsutilSourceHash* =
    "0746f5f8d406af344fd547f1c8daa5f5c33dbc293bb8d6a16d80b4bb88f59372"
  PsutilSourceRepository* = "https://github.com/giampaolo/psutil"
  PsutilModuleRoot* = "share/python-modules"
  PsutilScratch* = "$out/.psutil-build"
  PsutilExtension* = "_psutil_linux.abi3.so"
  PsutilNativeBuildDeps* = [
    "python3 >=3.6",
    "python-setuptools",
    "python-packaging",
    "gcc >=11",
    "sh",
    "mkdir",
    "cp",
    "rm",
    "chmod",
  ]
  PsutilBuildDeps* = [
    "python3 >=3.6",
    "linux-headers >=4.19",
  ]
  PsutilRuntimeDeps* = [
    "python3 >=3.6",
  ]

package pythonPsutilSource:
  versions:
    "7.2.2":
      sourceRevision = "release-" & PsutilVersion
      sourceUrl = PsutilSourceUrl
      sourceRepository = PsutilSourceRepository

  fetch:
    url: PsutilSourceUrl
    sha256: PsutilSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Runs `setup.py`; its headers and sysconfig select the extension ABI.
    "python3 >=3.6"
    ## `setup.py` imports setuptools, which imports packaging. Both are
    ## pure-Python module roots put on `PYTHONPATH` for this one step.
    "python-setuptools"
    "python-packaging"
    ## Compiles the extension and runs `setup.py`'s header probe.
    "gcc >=11"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  buildDeps:
    "python3 >=3.6"
    ## `<linux/ethtool.h>`, `<linux/sockios.h>`, `<linux/if.h>` and
    ## `<linux/version.h>`.
    "linux-headers >=4.19"

  config:
    discard

  executable `python-psutil`:
    build:
      shell "rm -rf " & PsutilScratch & " && mkdir -p " & PsutilScratch &
        " $out/bin $out/" & PsutilModuleRoot
      shell "cp -a $extracted/. " & PsutilScratch & "/src/"
      shell "cd " & PsutilScratch & "/src && " &
        "PYTHONPATH=\"$(python-packaging):$(python-setuptools)\" " &
        "PYTHONNOUSERSITE=1 PYTHONDONTWRITEBYTECODE=1 CC=gcc " &
        "python3 setup.py build " &
        "--build-base " & PsutilScratch & "/build " &
        "--build-lib " & PsutilScratch & "/lib " &
        "--build-temp " & PsutilScratch & "/temp"
      shell "cp -a " & PsutilScratch & "/lib/psutil $out/" & PsutilModuleRoot &
        "/"
      shell "rm -rf " & PsutilScratch
      shell "test -f $out/" & PsutilModuleRoot & "/psutil/__init__.py && " &
        "test -f $out/" & PsutilModuleRoot & "/psutil/" & PsutilExtension &
        " || { echo 'expected psutil with its " & PsutilExtension &
        " extension' >&2; exit 1; }"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-psutil"
      shell "chmod +x $out/bin/python-psutil"

  runtimeDeps:
    "python3 >=3.6"
