## click-default-group, a Click command group that falls back to a default
## subcommand, from the official PyPI sdist.
##
## sqlite-utils makes `query` its default command with it, so
## `sqlite-utils data.db "select ..."` runs a query. The distribution is one
## pure-Python module, `click_default_group.py`, which needs Click at run
## time. Like the catalog's other pure-Python modules, the module is copied
## from the sdist as-is, without running the flit build backend, and the
## module root is published through a `python-click-default-group` command.
## The sdist's `PKG-INFO` is installed as the distribution's `METADATA`, so
## `importlib.metadata` sees the module the way a wheel install shows it.
##
## The SHA-256 is the digest PyPI publishes for the sdist; it matches the
## bytes downloaded on 2026-12-10. Built in the cloud sandbox (V2).

import repro_project_dsl

const
  ClickDefaultGroupVersion* = "1.2.4"
  ClickDefaultGroupSourceUrl* =
    "https://files.pythonhosted.org/packages/1d/ce/edb087fb53de63dad3b36408ca30368f438738098e668b78c87f93cd41df/click_default_group-1.2.4.tar.gz"
  ClickDefaultGroupSourceHash* =
    "eb3f3c99ec0d456ca6cd2a7f08f7d4e91771bef51b01bdd9580cc6450fe1251e"
  ClickDefaultGroupSourceRepository* =
    "https://github.com/click-contrib/click-default-group"
  ClickDefaultGroupDistInfo* =
    "click_default_group-" & ClickDefaultGroupVersion & ".dist-info"

package pythonClickDefaultGroupSource:
  versions:
    "1.2.4":
      sourceRevision = "v" & ClickDefaultGroupVersion
      sourceUrl = ClickDefaultGroupSourceUrl
      sourceRepository = ClickDefaultGroupSourceRepository

  fetch:
    url: ClickDefaultGroupSourceUrl
    sha256: ClickDefaultGroupSourceHash
    extractStrip: 1

  nativeBuildDeps:
    discard

  executable `python-click-default-group`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules/" & ClickDefaultGroupDistInfo
      shell "cp -a $extracted/click_default_group.py $out/share/python-modules/"
      shell "cp $extracted/PKG-INFO $out/share/python-modules/" & ClickDefaultGroupDistInfo & "/METADATA"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-click-default-group"
      shell "chmod +x $out/bin/python-click-default-group"

  runtimeDeps:
    "python-click"
