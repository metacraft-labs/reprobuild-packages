## PyYAML Python module sourced from the official PyPI release.
##
## MkDocs reads `mkdocs.yml` with PyYAML. The sdist's pure-Python `lib/yaml`
## package and its `lib/_yaml` compatibility shim are copied as-is, without
## pip: the same two packages a build without the libyaml accelerator installs.
## The Cython extension (`yaml/_yaml.pyx`) is not built, so
## `yaml.__with_libyaml__` is false and the `C*Loader` / `C*Dumper` classes are
## absent; the pure-Python loaders and dumpers are complete. MkDocs and
## mkdocs-get-deps use `CSafeLoader` where it exists and otherwise fall back to
## `SafeLoader`, so without the accelerator they parse the same YAML, only more
## slowly. Needs Python 3.10 or newer.
##
## The sha256 is the digest PyPI publishes for this sdist; it matched the bytes
## downloaded on 2026-12-10. Built in the cloud sandbox (V2) on 2026-12-10: a
## `repro build` of this recipe with `--tool-provisioning=path`, then an import
## of its modules from the root its command prints.
##
## Prior art: nixpkgs `pkgs/development/python-modules/pyyaml/default.nix` at
## afcc6a9 (6.0.3) compiles the `_yaml` extension with Cython against libyaml,
## and Spack's `repos/spack_repo/builtin/packages/py_pyyaml/package.py` at
## 6421b5b (6.0.4, the digest pinned here) does the same under its `libyaml`
## variant, on by default. This recipe deviates from both: the catalog has no
## Linux libyaml (`libyaml-dev` is a Windows archive), so it ships the
## pure-Python package, and the `libyaml` variant is not mirrored as an option.

import repro_project_dsl

package pythonPyyamlSource:
  versions:
    "6.0.4":
      sourceRevision = "6.0.4"
      sourceUrl = "https://files.pythonhosted.org/packages/76/b8/c0b780928e2fb1c87e9e375818c6f121da2398b071012d1747be300b83f4/pyyaml-6.0.4.tar.gz"
      sourceRepository = "https://github.com/yaml/pyyaml"

  fetch:
    url: "https://files.pythonhosted.org/packages/76/b8/c0b780928e2fb1c87e9e375818c6f121da2398b071012d1747be300b83f4/pyyaml-6.0.4.tar.gz"
    sha256: "e24bf71af8a432d7808fabff134d38dfe16d3cbb41f2873bb4b1e42422de0a1a"
    extractStrip: 1

  nativeBuildDeps:
    # The shell helpers the actions below run; nothing is compiled.
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable `python-pyyaml`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules"
      shell "cp -a $extracted/lib/yaml $extracted/lib/_yaml $out/share/python-modules/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-pyyaml"
      shell "chmod +x $out/bin/python-pyyaml"

  runtimeDeps:
    discard
