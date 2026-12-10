## pathspec, gitignore-style path matching, from the official PyPI sdist.
##
## yamllint reads its `ignore:` patterns with it. pathspec is pure Python.
## The build copies the `pathspec` package and publishes the module root
## through a `python-pathspec` command, like the catalog's other Python
## modules. Upstream builds with flit, whose sdist carries no `.egg-info`
## directory, so the sdist's own `PKG-INFO` (the core metadata a wheel
## would carry as `METADATA`) is installed as `pathspec.egg-info/PKG-INFO`.
## `importlib.metadata` then sees an installed `pathspec` distribution, as
## it does for every other module of this recipe family.
##
## The optional `hyperscan` and `re2` matching back ends are native
## extensions from other projects and are not provided; pathspec falls back
## to its pure-Python matcher, which is its default.
##
## The SHA-256 below is the digest PyPI publishes for the sdist; the bytes
## downloaded on 2026-12-10 match it. Built in the cloud sandbox (V2).
##
## Prior art: Nixpkgs (`pkgs/development/python-modules/pathspec`) and Spack
## (`py-pathspec`) build the same sdist with flit-core, apply no patches and
## expose none of the optional back ends.

import repro_project_dsl

const
  PathspecVersion* = "1.1.1"
  PathspecSourceUrl* =
    "https://files.pythonhosted.org/packages/5a/82/42f767fc1c1143d6fd36efb827202a2d997a375e160a71eb2888a925aac1/pathspec-1.1.1.tar.gz"
  PathspecSourceHash* =
    "17db5ecd524104a120e173814c90367a96a98d07c45b2e10c2f3919fff91bf5a"
  PathspecSourceRepository* = "https://github.com/cpburnz/python-pathspec"
  PathspecModuleRoot* = "share/python-modules"
  PathspecInstalledEntries* = ["pathspec", "pathspec.egg-info"]
    ## What the module root holds: the import package and its metadata.
  PathspecNativeBuildDeps* = ["sh", "rm", "mkdir", "cp", "chmod"]

package pythonPathspecSource:
  versions:
    "1.1.1":
      sourceRevision = PathspecVersion
      sourceUrl = PathspecSourceUrl
      sourceRepository = PathspecSourceRepository

  fetch:
    url: PathspecSourceUrl
    sha256: PathspecSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "rm"
    "mkdir"
    "cp"
    "chmod"

  executable `python-pathspec`:
    build:
      shell "rm -rf $out/" & PathspecModuleRoot & " && mkdir -p $out/bin $out/" &
        PathspecModuleRoot & "/pathspec.egg-info"
      shell "cp -a $extracted/pathspec $out/" & PathspecModuleRoot & "/"
      shell "cp $extracted/PKG-INFO $out/" & PathspecModuleRoot &
        "/pathspec.egg-info/PKG-INFO"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-pathspec"
      shell "chmod +x $out/bin/python-pathspec"

  runtimeDeps:
    discard
