## installer, pypa's wheel installer, sourced from the official PyPI release.
##
## Source: the PyPI sdist of installer 1.1.0. Its SHA-256 is the digest PyPI
## publishes for the file, and it matches the bytes downloaded from it.
## Verification: not built.
##
## installer unpacks a wheel into a set of install directories and writes its
## RECORD, which is the install half of PEP 517 without pip. The build copies
## the sdist into a scratch directory inside `$out`, builds the wheel with the
## catalog's flit_core (`python3 -m flit_core.wheel`), keeps it under
## `share/python-wheels`, and installs it with installer's own API run from
## the copied `src/` tree, the bootstrap Nixpkgs uses for
## `python3.pkgs.bootstrap.installer`. Spack installs the same release from
## its wheel instead; this catalog builds from the sdist.
##
## The install maps both library schemes to the flat module root that every
## Python module in this catalog publishes (`share/python-modules`), console
## scripts to `libexec/python-scripts` and data to `$out`. No bytecode is
## written. reprobuild's standard library separately names a Nix-realized
## `installer` package; this recipe does not redefine it.

import repro_project_dsl

const
  InstallerVersion* = "1.1.0"
  InstallerSourceUrl* =
    "https://files.pythonhosted.org/packages/56/d3/2fab33d15004d41ae8e7b5d3e310510f7f34a7e1dd032a3e60d8b38d8fba/installer-1.1.0.tar.gz"
  InstallerSourceHash* =
    "5adc0c01ce62d809989e246987cd68944fe5df8af562d0358f65b2ab15cb5de7"
  InstallerSourceRepository* = "https://github.com/pypa/installer"
  InstallerWheel* = "installer-" & InstallerVersion & "-py3-none-any.whl"
  InstallerNativeBuildDeps* = [
    "python3 >=3.10",
    "python-flit-core",
    "sh",
    "mkdir",
    "cp",
    "rm",
    "chmod",
  ]
  InstallerRuntimeDeps* = ["python3 >=3.10"]
  InstallerBuildEnv* = "SOURCE_DATE_EPOCH=315532800 PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1"
  ## Installs the wheels named after `$out` into this catalog's flat layout
  ## through installer's public API; `installer` must be importable.
  InstallerWheelInstall* =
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

package pythonInstallerSource:
  versions:
    "1.1.0":
      sourceRevision = InstallerVersion
      sourceUrl = InstallerSourceUrl
      sourceRepository = InstallerSourceRepository

  fetch:
    url: InstallerSourceUrl
    sha256: InstallerSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## Builds the wheel and runs installer from its own source tree.
    "python3 >=3.10"
    ## The PEP 517 backend named in installer's `pyproject.toml`.
    "python-flit-core"
    "sh"
    "mkdir"
    "cp"
    "rm"
    "chmod"

  executable `python-installer`:
    build:
      shell "rm -rf $out/.installer-build && mkdir -p $out/.installer-build " &
        "$out/bin $out/share/python-modules $out/share/python-wheels"
      shell "cp -a $extracted/. $out/.installer-build/src/"
      shell "cd $out/.installer-build/src && " & InstallerBuildEnv & " " &
        "PYTHONPATH=\"$(python-flit-core)\" " &
        "python3 -m flit_core.wheel --outdir $out/share/python-wheels"
      shell InstallerBuildEnv & " PYTHONPATH=\"$out/.installer-build/src/src\" " &
        InstallerWheelInstall & " $out/share/python-wheels/" & InstallerWheel
      shell "rm -rf $out/.installer-build"
      shell "PYTHONDONTWRITEBYTECODE=1 PYTHONNOUSERSITE=1 " &
        "PYTHONPATH=\"$out/share/python-modules\" " &
        "python3 -c 'import installer, installer.destinations, installer.sources'"
      shell "test -f $out/share/python-modules/installer-" & InstallerVersion &
        ".dist-info/RECORD"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-installer"
      shell "chmod +x $out/bin/python-installer"

  runtimeDeps:
    "python3 >=3.10"
