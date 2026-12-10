## gbinder-python, the Python binding for libgbinder, from its upstream tag.
##
## The binding is one Cython extension module, `gbinder`, generated from
## `gbinder.pyx` and linked against libgbinder, which upstream's `setup.py`
## finds through pkg-config. Upstream publishes no release assets or PyPI
## sdist, only tags, so the fetch pins the GitHub tag archive. Its SHA-512
## is the one Fedora records for `gbinder-python-1.3.0.tar.gz`; the SHA-256
## below is of the same bytes.
##
## The build copies the source into a scratch directory inside `$out`
## (Cython writes `gbinder.c` beside the `.pyx`), runs `setup.py build_ext`
## with the catalog's setuptools and Cython module roots on `PYTHONPATH`,
## and keeps only the extension module. Like the catalog's other Python
## modules it publishes the module root through a `python-gbinder` command.

import repro_project_dsl

const
  GbinderPythonVersion* = "1.3.0"
  GbinderPythonSourceUrl* =
    "https://github.com/waydroid/gbinder-python/archive/refs/tags/" &
      GbinderPythonVersion & ".tar.gz"
  GbinderPythonSourceHash* =
    "5a9dfabd51285950dfba5db35f98ef3b3576d4bacb95c421b09e0fdabe781acf"
  GbinderPythonSourceRepository* = "https://github.com/waydroid/gbinder-python"
  GbinderPythonModuleRoot* = "share/python-modules"
  GbinderPythonNativeBuildDeps* = [
    "python3 >=3.9",
    "python-setuptools",
    "python-cython",
    "gcc >=11",
    "pkg-config",
    "sh",
    "mkdir",
    "cp",
    "rm",
    "chmod",
  ]
  GbinderPythonBuildDeps* = [
    "python3 >=3.9",
    "libgbinder >=1.1.56",
  ]

package pythonGbinderSource:
  versions:
    "1.3.0":
      sourceRevision = GbinderPythonVersion
      sourceUrl = GbinderPythonSourceUrl
      sourceRepository = GbinderPythonSourceRepository

  fetch:
    url: GbinderPythonSourceUrl
    sha256: GbinderPythonSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Runs `setup.py`; its headers and sysconfig select the extension ABI.
    "python3 >=3.9"
    ## `setup.py` imports setuptools and Cython.Build; both are pure Python
    ## module roots put on PYTHONPATH for this one step.
    "python-setuptools"
    "python-cython"
    ## Compiles the generated `gbinder.c`.
    "gcc >=11"
    ## `setup.py` asks pkg-config for libgbinder's flags.
    "pkg-config"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  buildDeps:
    "python3 >=3.9"
    "libgbinder >=1.1.56"

  executable `python-gbinder`:
    build:
      shell "rm -rf $out/.gbinder-build && mkdir -p $out/.gbinder-build $out/bin $out/" &
        GbinderPythonModuleRoot
      shell "cp -a $extracted/. $out/.gbinder-build/src/"
      shell "cd $out/.gbinder-build/src && " &
        "PYTHONPATH=\"$(python-setuptools):$(python-cython)\" PYTHONNOUSERSITE=1 " &
        "python3 setup.py build_ext " &
        "--build-lib $out/" & GbinderPythonModuleRoot & " " &
        "--build-temp $out/.gbinder-build/temp"
      shell "rm -rf $out/.gbinder-build"
      shell "set -- $out/" & GbinderPythonModuleRoot & "/gbinder*.so; " &
        "test \"$#\" -eq 1 && test -f \"$1\" || " &
        "{ echo 'expected one gbinder extension module' >&2; exit 1; }"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-gbinder"
      shell "chmod +x $out/bin/python-gbinder"

  runtimeDeps:
    "python3 >=3.9"
    "libgbinder >=1.1.56"
