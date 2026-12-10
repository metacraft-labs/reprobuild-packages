## PyYAML, the YAML parser and emitter, from the official PyPI sdist.
##
## yamllint parses with it. The build installs PyYAML's pure-Python
## implementation the way its `setup.py` lays out `packages=['yaml', '_yaml']`
## under `lib/`: it copies `yaml`, the `_yaml` compatibility stub and the
## `PyYAML.egg-info` directory setuptools generated into the sdist, and
## publishes the module root through a `python-pyyaml` command, like the
## catalog's other Python modules.
##
## The optional libyaml binding (`yaml._yaml`, behind `yaml.CLoader` and
## `yaml.CDumper`) is not built, so `yaml.__with_libyaml__` is False. That
## is the one place this recipe departs from its prior art: Spack's
## `py-pyyaml` has a `libyaml` variant that defaults to on, and Nixpkgs
## builds the binding with Cython against its libyaml. Building it here
## needs a Linux libyaml recipe, which the catalog does not have yet, and a
## compiled extension, where this recipe family is pure Python. The pure
## loaders and dumpers are complete; yamllint uses them.
##
## The SHA-256 below is the digest PyPI publishes for the sdist; the bytes
## downloaded on 2026-12-10 match it. Built in the cloud sandbox (V2).
##
## Prior art: Nixpkgs (`pkgs/development/python-modules/pyyaml`, 6.0.3 at
## the time of writing) and Spack (`py-pyyaml`, 6.0.4) apply no patches.

import repro_project_dsl

const
  PyyamlVersion* = "6.0.4"
  PyyamlSourceUrl* =
    "https://files.pythonhosted.org/packages/76/b8/c0b780928e2fb1c87e9e375818c6f121da2398b071012d1747be300b83f4/pyyaml-6.0.4.tar.gz"
  PyyamlSourceHash* =
    "e24bf71af8a432d7808fabff134d38dfe16d3cbb41f2873bb4b1e42422de0a1a"
  PyyamlSourceRepository* = "https://github.com/yaml/pyyaml"
  PyyamlModuleRoot* = "share/python-modules"
  PyyamlInstalledEntries* = ["yaml", "_yaml", "PyYAML.egg-info"]
    ## What the module root holds: both packages `setup.py` installs and
    ## their metadata.
  PyyamlNativeBuildDeps* = ["sh", "rm", "mkdir", "cp", "chmod"]

package pythonPyyamlSource:
  versions:
    "6.0.4":
      sourceRevision = PyyamlVersion
      sourceUrl = PyyamlSourceUrl
      sourceRepository = PyyamlSourceRepository

  fetch:
    url: PyyamlSourceUrl
    sha256: PyyamlSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "rm"
    "mkdir"
    "cp"
    "chmod"

  executable `python-pyyaml`:
    build:
      shell "rm -rf $out/" & PyyamlModuleRoot & " && mkdir -p $out/bin $out/" &
        PyyamlModuleRoot
      shell "cp -a $extracted/lib/yaml $extracted/lib/_yaml " &
        "$extracted/lib/PyYAML.egg-info $out/" & PyyamlModuleRoot & "/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-pyyaml"
      shell "chmod +x $out/bin/python-pyyaml"

  runtimeDeps:
    discard
