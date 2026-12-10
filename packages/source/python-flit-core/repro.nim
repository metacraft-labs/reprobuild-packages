## flit_core sourced from the official PyPI release, built as a wheel by
## itself and installed without pip.
##
## Source: the PyPI sdist of flit_core 4.2.0. Its SHA-256 is the digest PyPI
## publishes for the file, and it matches the bytes downloaded from it.
## Verification: not built.
##
## flit_core is its own build backend (`backend-path = ["."]` in its
## `pyproject.toml`), which is how it bootstraps the PEP 517 chain. The build
## copies the sdist into a scratch directory inside `$out`, runs
## `python3 -m flit_core.wheel` there, keeps the wheel under
## `share/python-wheels` for offline consumers, and unpacks it into the module
## root with upstream's `bootstrap_install.py`. This is the bootstrap Nixpkgs
## uses for `python3.pkgs.bootstrap.flit-core`; Spack's `py-flit-core`
## installs the same sdist with pip, which this catalog does not have.
## `SOURCE_DATE_EPOCH` fixes the wheel's zip timestamps, and no bytecode is
## written, so the output does not depend on the build time.

import repro_project_dsl

const
  FlitCoreVersion* = "4.2.0"
  FlitCoreSourceUrl* =
    "https://files.pythonhosted.org/packages/d3/8b/0370578a456986d6995344967a479dd5c9d4e064681550c2a9594bb58b4a/flit_core-4.2.0.tar.gz"
  FlitCoreSourceHash* =
    "84e4e4d8fdd45ba2613800a3ebc6834de26d47ec9746efc3719f94181137b460"
  FlitCoreSourceRepository* = "https://github.com/pypa/flit"
  FlitCoreWheel* = "flit_core-" & FlitCoreVersion & "-py3-none-any.whl"
  FlitCoreNativeBuildDeps* = [
    "python3 >=3.8",
    "sh",
    "mkdir",
    "cp",
    "rm",
    "chmod",
  ]
  FlitCoreRuntimeDeps* = ["python3 >=3.8"]
  ## Fixed environment for every Python step: zip timestamps from
  ## SOURCE_DATE_EPOCH (1980-01-01, the earliest a zip records), no
  ## bytecode beside the copied sources and no user site-packages.
  FlitCoreBuildEnv* = "SOURCE_DATE_EPOCH=315532800 PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1"

package pythonFlitCoreSource:
  versions:
    "4.2.0":
      sourceRevision = FlitCoreVersion
      sourceUrl = FlitCoreSourceUrl
      sourceRepository = FlitCoreSourceRepository

  fetch:
    url: FlitCoreSourceUrl
    sha256: FlitCoreSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Runs flit_core's own wheel builder and the bootstrap installer.
    "python3 >=3.8"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable `python-flit-core`:
    build:
      shell "rm -rf $out/.flit-core-build && mkdir -p $out/.flit-core-build " &
        "$out/bin $out/share/python-modules $out/share/python-wheels"
      shell "cp -a $extracted/. $out/.flit-core-build/src/"
      shell "cd $out/.flit-core-build/src && " & FlitCoreBuildEnv & " " &
        "python3 -m flit_core.wheel --outdir $out/share/python-wheels"
      shell "cd $out/.flit-core-build/src && " & FlitCoreBuildEnv & " " &
        "python3 bootstrap_install.py $out/share/python-wheels/" & FlitCoreWheel &
        " --installdir $out/share/python-modules"
      shell "rm -rf $out/.flit-core-build"
      shell "test -f $out/share/python-modules/flit_core/buildapi.py && " &
        "test -d $out/share/python-modules/flit_core-" & FlitCoreVersion & ".dist-info"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-flit-core"
      shell "chmod +x $out/bin/python-flit-core"

  runtimeDeps:
    "python3 >=3.8"
