## mccabe, the complexity checker behind flake8's `C90` code, from the
## official PyPI sdist.
##
## mccabe is one pure-Python module. The build copies `mccabe.py` and the
## `mccabe.egg-info` directory setuptools generated into the sdist, and
## publishes the module root through a `python-mccabe` command, like the
## catalog's other Python modules. The metadata is what makes mccabe a
## flake8 plugin: its `entry_points.txt` registers `C90 = mccabe:McCabeChecker`
## in the `flake8.extension` group, and without it flake8 rejects
## `--max-complexity`.
##
## The SHA-256 below is the digest PyPI publishes for the sdist; the bytes
## downloaded on 2026-12-10 match it. Built in the cloud sandbox (V2).
##
## Prior art: Nixpkgs (`pkgs/development/python-modules/mccabe`) and Spack
## (`py-mccabe`) build the same sdist with setuptools and apply no patches
## to 0.7.0. Neither declares a run dependency other than Python.

import repro_project_dsl

const
  MccabeVersion* = "0.7.0"
  MccabeSourceUrl* =
    "https://files.pythonhosted.org/packages/e7/ff/0ffefdcac38932a54d2b5eed4e0ba8a408f215002cd178ad1df0f2806ff8/mccabe-0.7.0.tar.gz"
  MccabeSourceHash* =
    "348e0240c33b60bbdf4e523192ef919f28cb2c3d7d5c7794f74009290f236325"
  MccabeSourceRepository* = "https://github.com/PyCQA/mccabe"
  MccabeModuleRoot* = "share/python-modules"
  MccabeInstalledEntries* = ["mccabe.py", "mccabe.egg-info"]
    ## What the module root holds: the module and its metadata.
  MccabeNativeBuildDeps* = ["sh", "rm", "mkdir", "cp", "chmod"]

package pythonMccabeSource:
  versions:
    "0.7.0":
      sourceRevision = MccabeVersion
      sourceUrl = MccabeSourceUrl
      sourceRepository = MccabeSourceRepository

  fetch:
    url: MccabeSourceUrl
    sha256: MccabeSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "rm"
    "mkdir"
    "cp"
    "chmod"

  executable `python-mccabe`:
    build:
      shell "rm -rf $out/" & MccabeModuleRoot & " && mkdir -p $out/bin $out/" &
        MccabeModuleRoot
      shell "cp -a $extracted/mccabe.py $extracted/mccabe.egg-info $out/" &
        MccabeModuleRoot & "/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-mccabe"
      shell "chmod +x $out/bin/python-mccabe"

  runtimeDeps:
    discard
