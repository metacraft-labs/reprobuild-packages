## mkdocs-get-deps Python module sourced from the official PyPI release.
##
## Backs `mkdocs get-deps`, which lists the PyPI packages the plugins, themes
## and Markdown extensions named in an `mkdocs.yml` come from. The sdist's
## `mkdocs_get_deps` package is copied as-is, without pip. It imports
## mergedeep, platformdirs and PyYAML, and needs Python 3.9 or newer (the
## `importlib-metadata` backport it names applies only before 3.10). Its own
## `mkdocs-get-deps` console script is not exported: the module is what MkDocs
## uses.
##
## The sha256 is the digest PyPI publishes for this sdist; it matched the bytes
## downloaded on 2026-12-10. Built in the cloud sandbox (V2) on 2026-12-10: a
## `repro build` of this recipe with `--tool-provisioning=path`, then an import
## of its modules from the root its command prints.
##
## Prior art: nixpkgs
## `pkgs/development/python-modules/mkdocs-get-deps/default.nix` at afcc6a9
## packages 0.2.0 with mergedeep, platformdirs and PyYAML, as here, and
## importlib-metadata, which upstream requires only before Python 3.10; the
## catalog's Python is newer, so it is left out. Spack has no package for it.

import repro_project_dsl

package pythonMkdocsGetDepsSource:
  versions:
    "0.2.2":
      sourceRevision = "0.2.2"
      sourceUrl = "https://files.pythonhosted.org/packages/ce/25/b3cccb187655b9393572bde9b09261d267c3bf2f2cdabe347673be5976a6/mkdocs_get_deps-0.2.2.tar.gz"
      sourceRepository = "https://github.com/mkdocs/get-deps"

  fetch:
    url: "https://files.pythonhosted.org/packages/ce/25/b3cccb187655b9393572bde9b09261d267c3bf2f2cdabe347673be5976a6/mkdocs_get_deps-0.2.2.tar.gz"
    sha256: "8ee8d5f316cdbbb2834bc1df6e69c08fe769a83e040060de26d3c19fad3599a1"
    extractStrip: 1

  nativeBuildDeps:
    # The shell helpers the actions below run; nothing is compiled.
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable `python-mkdocs-get-deps`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules"
      shell "cp -a $extracted/mkdocs_get_deps $out/share/python-modules/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-mkdocs-get-deps"
      shell "chmod +x $out/bin/python-mkdocs-get-deps"

  runtimeDeps:
    "python-mergedeep"
    "python-platformdirs"
    "python-pyyaml"
