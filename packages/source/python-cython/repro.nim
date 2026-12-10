## Cython sourced from the official PyPI release and built as a wheel through
## the catalog's PEP 517 frontend.
##
## Source: the PyPI sdist of Cython 3.3.2. Its SHA-256 is the digest PyPI
## publishes for the file, and it matches the bytes downloaded from it.
## Verification: not built.
##
## Cython translates `.pyx` modules to C; `python-gbinder` generates its
## extension module with it, and later Python packages with C extensions do
## the same. Upstream's build backend is setuptools (`setup.py`, no
## `pyproject.toml`). The build copies the sdist into a scratch directory
## inside `$out` (setuptools writes `build/` and `*.egg-info` beside the
## sources), runs `python3 -m build --wheel --no-isolation
## --skip-dependency-check` with the catalog's build, pyproject-hooks,
## packaging and setuptools module roots on `PYTHONPATH`, keeps the wheel
## under `share/python-wheels`, and installs it into the flat module root with
## the catalog's installer. Console scripts (`cython`, `cythonize`, `cygdb`)
## land in `libexec/python-scripts`; consumers run `python3 -m cython` with
## the module root on `PYTHONPATH`.
##
## Option, mirroring upstream's `--no-cython-compile` switch:
##
## * `-d:pythonCythonCompiled=true` (the default): Cython compiles its own
##   compiler and runtime modules into C extensions for the target Python,
##   which is what Nixpkgs' `cython` and Spack's `py-cython` build (neither
##   offers a pure-Python variant). It needs a C compiler and the
##   interpreter's headers, and the module root is then specific to that
##   Python's ABI.
## * `-d:pythonCythonCompiled=false`: `NO_CYTHON_COMPILE=true`, a pure-Python
##   wheel that runs on any Python 3.9 or newer, slower but with no compiler.
##
## Nixpkgs and Spack also export `CYTHON_FORCE_REGEN=1` to dependents so that
## C files shipped in an sdist are regenerated with this Cython; this catalog
## has no dependent-environment hook, so a consumer that wants that sets it
## in its own build step.

import repro_project_dsl

const
  pythonCythonCompiled* {.booldefine.} = true
  CythonVersion* = "3.3.2"
  CythonSourceUrl* =
    "https://files.pythonhosted.org/packages/98/de/dff7f5fcfd06a947b16bbd66568e3e8f291cd9a17c35fd04b43b5a7ad3bf/cython-3.3.2.tar.gz"
  CythonSourceHash* =
    "e789d9fd939b74fb8c572fc2b689e3b14bd141ba95243693a546064c8179a1d3"
  CythonSourceRepository* = "https://github.com/cython/cython"
  CythonNativeBuildDeps* = [
    "python3 >=3.11",
    "python-build",
    "python-pyproject-hooks",
    "python-packaging",
    "python-setuptools",
    "python-installer",
    "gcc >=11",
    "sh",
    "mkdir",
    "cp",
    "rm",
    "chmod",
  ]
  CythonRuntimeDeps* = ["python3 >=3.9"]
  CythonBuildEnv* = "SOURCE_DATE_EPOCH=315532800 PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1" &
    (if pythonCythonCompiled: "" else: " NO_CYTHON_COMPILE=true")
  ## Installs the wheels named after `$out` into this catalog's flat layout
  ## through installer's public API; `installer` must be importable.
  CythonWheelInstall* =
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

package pythonCythonSource:
  versions:
    "3.3.2":
      sourceRevision = CythonVersion
      sourceUrl = CythonSourceUrl
      sourceRepository = CythonSourceRepository

  fetch:
    url: CythonSourceUrl
    sha256: CythonSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Runs the frontend; build needs 3.11 here (see `python-build`).
    "python3 >=3.11"
    ## The PEP 517 frontend and its run-time modules.
    "python-build"
    "python-pyproject-hooks"
    "python-packaging"
    ## Cython's build backend.
    "python-setuptools"
    ## Installs the built wheel.
    "python-installer"
    ## Compiles Cython's accelerator modules (default option).
    "gcc >=11"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable `python-cython`:
    build:
      shell "rm -rf $out/.cython-build && mkdir -p $out/.cython-build " &
        "$out/bin $out/share/python-modules $out/share/python-wheels"
      shell "cp -a $extracted/. $out/.cython-build/src/"
      shell "cd $out/.cython-build/src && " & CythonBuildEnv & " " &
        "PYTHONPATH=\"$(python-build):$(python-pyproject-hooks):" &
        "$(python-packaging):$(python-setuptools)\" " &
        "python3 -m build --wheel --no-isolation --skip-dependency-check " &
        "--outdir $out/share/python-wheels ."
      shell "set -- $out/share/python-wheels/cython-" & CythonVersion & "-*.whl; " &
        "test \"$#\" -eq 1 && test -f \"$1\" || " &
        "{ echo 'expected one Cython wheel' >&2; exit 1; }"
      shell CythonBuildEnv & " PYTHONPATH=\"$(python-installer)\" " &
        CythonWheelInstall & " $out/share/python-wheels/cython-" & CythonVersion &
        "-*.whl"
      shell "rm -rf $out/.cython-build"
      shell "PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1 " &
        "PYTHONPATH=\"$out/share/python-modules\" python3 -m cython --version"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-cython"
      shell "chmod +x $out/bin/python-cython"

  runtimeDeps:
    "python3 >=3.9"
