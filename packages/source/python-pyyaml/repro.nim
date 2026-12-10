## PyYAML, the YAML parser and emitter for Python, from its PyPI sdist.
##
## tmuxp reads its workspace files with it (`import yaml` at the top of the
## CLI), so it is a hard runtime requirement of `tmuxp` here.
##
## Only the pure-Python implementation is realized. Upstream's `setup.py`
## installs the packages `yaml` and `_yaml` from `lib/` and adds the
## optional `yaml._yaml` C extension when libyaml and Cython are present;
## without it `yaml.__with_libyaml__` is False and every loader and dumper
## is the pure-Python one. The two package directories are copied as-is,
## without pip, like the catalog's other pure-Python modules.
##
## Prior art: Spack's `py-pyyaml` lists this sdist and digest, with a
## `libyaml` variant that defaults to on; nixpkgs builds the GitHub tag with
## Cython against libyaml. This recipe is the `~libyaml` configuration: the
## catalog has no libyaml for Linux to bind, and the extension only speeds
## up `CLoader`/`CDumper`, which tmuxp does not ask for.
##
## Digest: PyPI's published SHA-256 for the sdist, which the downloaded file
## matched (2026-12-10). Built in the cloud sandbox (V2): a
## `--tool-provisioning=path` build whose module root imports as
## yaml 6.0.4, without the libyaml extension, and loads a document.

import repro_project_dsl

const
  PyyamlVersion* = "6.0.4"
  PyyamlSourceUrl* = "https://files.pythonhosted.org/packages/76/b8/c0b780928e2fb1c87e9e375818c6f121da2398b071012d1747be300b83f4/pyyaml-6.0.4.tar.gz"
  PyyamlSourceSha256* =
    "e24bf71af8a432d7808fabff134d38dfe16d3cbb41f2873bb4b1e42422de0a1a"
  PyyamlModuleRoot* = "share/python-modules"
  PyyamlNativeBuildDeps* = [
    "sh",
    "mkdir",
    "cp",
    "chmod",
  ]

package pythonPyyamlSource:
  versions:
    "6.0.4":
      sourceRevision = PyyamlVersion
      sourceUrl = PyyamlSourceUrl
      sourceRepository = "https://github.com/yaml/pyyaml"

  fetch:
    url: PyyamlSourceUrl
    sha256: PyyamlSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    ## The copy and the module-root command below; no interpreter or
    ## compiler runs at build time.
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable `python-pyyaml`:
    build:
      shell "mkdir -p $out/bin $out/" & PyyamlModuleRoot
      # The two packages `setup.py` installs (`packages=['yaml', '_yaml']`).
      shell "cp -a $extracted/lib/yaml $extracted/lib/_yaml $out/" &
        PyyamlModuleRoot & "/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-pyyaml"
      shell "chmod +x $out/bin/python-pyyaml"

  runtimeDeps:
    discard
