## pyproject-hooks, the PEP 517 hook caller, sourced from the official PyPI
## release.
##
## Source: the PyPI sdist of pyproject_hooks 1.3.3. Its SHA-256 is the digest
## PyPI publishes for the file, and it matches the bytes downloaded from it.
## Verification: not built.
##
## pyproject-hooks runs a project's build backend in a subprocess and calls
## its PEP 517 hooks; `python-build` is the frontend built on it. It has no
## runtime dependencies. The build copies the sdist into a scratch directory
## inside `$out`, builds the wheel with the catalog's flit_core, keeps it
## under `share/python-wheels`, and installs it into the flat module root with
## the catalog's installer, as Nixpkgs does for its bootstrap
## `pyproject-hooks` (flit-core build, installer install). Spack's
## `py-pyproject-hooks` uses the same backend through pip.
##
## reprobuild's standard library separately names a Nix-realized
## `pyproject_hooks` package; this recipe does not redefine it.

import repro_project_dsl

const
  PyprojectHooksVersion* = "1.3.3"
  PyprojectHooksSourceUrl* =
    "https://files.pythonhosted.org/packages/6d/5d/f2ddeef4a855a102aaae5e97826a0260007522ab504421b75addfdb1517c/pyproject_hooks-1.3.3.tar.gz"
  PyprojectHooksSourceHash* =
    "defda19b854fa0d3bd4f76ea4ddcba8abd7dcfcdd585a6690ade050744fc5f43"
  PyprojectHooksSourceRepository* = "https://github.com/pypa/pyproject-hooks"
  PyprojectHooksWheel* =
    "pyproject_hooks-" & PyprojectHooksVersion & "-py3-none-any.whl"
  PyprojectHooksNativeBuildDeps* = [
    "python3 >=3.8",
    "python-flit-core",
    "python-installer",
    "sh",
    "mkdir",
    "cp",
    "rm",
    "chmod",
  ]
  PyprojectHooksRuntimeDeps* = ["python3 >=3.8"]
  PyprojectHooksBuildEnv* = "SOURCE_DATE_EPOCH=315532800 PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1"
  ## Installs the wheels named after `$out` into this catalog's flat layout
  ## through installer's public API; `installer` must be importable.
  PyprojectHooksWheelInstall* =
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

package pythonPyprojectHooksSource:
  versions:
    "1.3.3":
      sourceRevision = PyprojectHooksVersion
      sourceUrl = PyprojectHooksSourceUrl
      sourceRepository = PyprojectHooksSourceRepository

  fetch:
    url: PyprojectHooksSourceUrl
    sha256: PyprojectHooksSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "python3 >=3.8"
    ## The PEP 517 backend named in pyproject-hooks' `pyproject.toml`.
    "python-flit-core"
    ## Installs the built wheel.
    "python-installer"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable `python-pyproject-hooks`:
    build:
      shell "rm -rf $out/.pyproject-hooks-build && mkdir -p " &
        "$out/.pyproject-hooks-build $out/bin $out/share/python-modules " &
        "$out/share/python-wheels"
      shell "cp -a $extracted/. $out/.pyproject-hooks-build/src/"
      shell "cd $out/.pyproject-hooks-build/src && " & PyprojectHooksBuildEnv &
        " PYTHONPATH=\"$(python-flit-core)\" " &
        "python3 -m flit_core.wheel --outdir $out/share/python-wheels"
      shell PyprojectHooksBuildEnv & " PYTHONPATH=\"$(python-installer)\" " &
        PyprojectHooksWheelInstall & " $out/share/python-wheels/" &
        PyprojectHooksWheel
      shell "rm -rf $out/.pyproject-hooks-build"
      shell "PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1 " &
        "PYTHONPATH=\"$out/share/python-modules\" " &
        "python3 -c 'import pyproject_hooks; pyproject_hooks.BuildBackendHookCaller'"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-pyproject-hooks"
      shell "chmod +x $out/bin/python-pyproject-hooks"

  runtimeDeps:
    "python3 >=3.8"
