## build, pypa's PEP 517 build frontend (`python -m build`), sourced from the
## official PyPI release.
##
## Source: the PyPI sdist of build 1.6.1. Its SHA-256 is the digest PyPI
## publishes for the file, and it matches the bytes downloaded from it.
## Verification: not built.
##
## build turns a source tree into a wheel or sdist by calling the backend its
## `pyproject.toml` names, through pyproject-hooks. Offline, a consumer runs
## it as `python3 -m build --wheel --no-isolation --skip-dependency-check`
## with the backend's module roots on `PYTHONPATH`:
##
## * `--no-isolation` uses the modules already on the path instead of
##   creating a virtual environment and downloading the backend, as Nixpkgs'
##   `pypa-build-hook` does.
## * `--skip-dependency-check` is added because this catalog's hand-copied
##   module roots (`python-packaging`, `python-setuptools`) carry no
##   `.dist-info` metadata, so build's `importlib.metadata` check could not
##   see them. Nixpkgs does not need it: its modules are installed wheels.
##
## The recipe builds build with itself, run from the copied `src/` tree
## (backend flit_core), so the frontend, pyproject-hooks and the backend are
## all exercised before the wheel is kept under `share/python-wheels` and
## installed into the flat module root with the catalog's installer.
## Dependencies follow upstream, Nixpkgs and Spack: packaging and
## pyproject-hooks at run time; tomli and importlib-metadata only for Python
## older than 3.11, which this recipe does not support. Spack's `virtualenv`
## variant (off by default) has no counterpart here: isolated builds need a
## package index, which offline builds do not have.

import repro_project_dsl

const
  BuildVersion* = "1.6.1"
  BuildSourceUrl* =
    "https://files.pythonhosted.org/packages/bd/67/4898a44ea4f3f8e213b0954ec0aa0a16971d62a6212d6ea3931e97115b99/build-1.6.1.tar.gz"
  BuildSourceHash* =
    "51cc11666391ab6f092070437ac747002ff46f3e4113a3622177ee6b488bfc53"
  BuildSourceRepository* = "https://github.com/pypa/build"
  BuildWheel* = "build-" & BuildVersion & "-py3-none-any.whl"
  BuildNativeBuildDeps* = [
    "python3 >=3.11",
    "python-flit-core",
    "python-installer",
    "python-packaging",
    "python-pyproject-hooks",
    "sh",
    "mkdir",
    "cp",
    "rm",
    "chmod",
  ]
  BuildRuntimeDeps* = [
    "python3 >=3.11",
    "python-packaging",
    "python-pyproject-hooks",
  ]
  BuildBuildEnv* = "SOURCE_DATE_EPOCH=315532800 PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1"
  ## The offline frontend invocation this recipe uses and documents.
  BuildOfflineWheel* =
    "python3 -m build --wheel --no-isolation --skip-dependency-check"
  ## Installs the wheels named after `$out` into this catalog's flat layout
  ## through installer's public API; `installer` must be importable.
  BuildWheelInstall* =
    "python3 -c \"import sys, zipfile; " &
    "from installer import install; " &
    "from installer.destinations import SchemeDictionaryDestination; " &
    "from installer.sources import WheelFile; " &
    "out = sys.argv[1]; mods = out + '/share/python-modules'; " &
    "scheme = {'purelib': mods, 'platlib': mods, " &
    "'scripts': out + '/libexec/python-scripts', " &
    "'data': out, 'headers': out + '/include'}; " &
    "[install(WheelFile(zipfile.ZipFile(w)), " &
    "SchemeDictionaryDestination(scheme, interpreter='/usr/bin/env python3', " &
    "script_kind='posix'), {}) for w in sys.argv[2:]]\" $out"

package pythonBuildSource:
  versions:
    "1.6.1":
      sourceRevision = BuildVersion
      sourceUrl = BuildSourceUrl
      sourceRepository = BuildSourceRepository

  fetch:
    url: BuildSourceUrl
    sha256: BuildSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## build needs 3.10; tomli would be needed below 3.11, so the recipe
    ## asks for 3.11 instead of adding it.
    "python3 >=3.11"
    ## The PEP 517 backend named in build's `pyproject.toml`.
    "python-flit-core"
    ## Installs the built wheel.
    "python-installer"
    ## build's own run-time modules, used here to build build.
    "python-packaging"
    "python-pyproject-hooks"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable `python-build`:
    build:
      shell "rm -rf $out/.build-build && mkdir -p $out/.build-build " &
        "$out/bin $out/share/python-modules $out/share/python-wheels"
      shell "cp -a $extracted/. $out/.build-build/src/"
      shell "cd $out/.build-build/src && " & BuildBuildEnv & " " &
        "PYTHONPATH=\"$out/.build-build/src/src:$(python-pyproject-hooks):" &
        "$(python-packaging):$(python-flit-core)\" " &
        BuildOfflineWheel & " --outdir $out/share/python-wheels ."
      shell BuildBuildEnv & " PYTHONPATH=\"$(python-installer)\" " &
        BuildWheelInstall & " $out/share/python-wheels/" & BuildWheel
      shell "rm -rf $out/.build-build"
      shell "PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1 " &
        "PYTHONPATH=\"$out/share/python-modules:$(python-pyproject-hooks):" &
        "$(python-packaging)\" python3 -m build --version"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-build"
      shell "chmod +x $out/bin/python-build"

  runtimeDeps:
    "python3 >=3.11"
    "python-packaging"
    "python-pyproject-hooks"
