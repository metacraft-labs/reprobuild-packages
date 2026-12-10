## pyyaml_env_tag Python module sourced from the official PyPI release.
##
## Provides the `!ENV` tag with which `mkdocs.yml` reads a setting from an
## environment variable. The sdist's single module `yaml_env_tag.py` is copied
## as-is, without pip. It imports PyYAML (`python-pyyaml`) and needs Python 3.9
## or newer.
##
## The sha256 is the digest PyPI publishes for this sdist; it matched the bytes
## downloaded on 2026-12-10. Built in the cloud sandbox (V2) on 2026-12-10: a
## `repro build` of this recipe with `--tool-provisioning=path`, then an import
## of its modules from the root its command prints.
##
## Prior art: nixpkgs
## `pkgs/development/python-modules/pyyaml-env-tag/default.nix` at afcc6a9
## packages 1.1 with PyYAML as its only dependency, as here; Spack's
## `repos/spack_repo/builtin/packages/py_pyyaml_env_tag/package.py` at 6421b5b
## stops at 0.1. Neither has options.

import repro_project_dsl

package pythonPyyamlEnvTagSource:
  versions:
    "1.1":
      sourceRevision = "1.1"
      sourceUrl = "https://files.pythonhosted.org/packages/eb/2e/79c822141bfd05a853236b504869ebc6b70159afc570e1d5a20641782eaa/pyyaml_env_tag-1.1.tar.gz"
      sourceRepository = "https://github.com/waylan/pyyaml-env-tag"

  fetch:
    url: "https://files.pythonhosted.org/packages/eb/2e/79c822141bfd05a853236b504869ebc6b70159afc570e1d5a20641782eaa/pyyaml_env_tag-1.1.tar.gz"
    sha256: "2eb38b75a2d21ee0475d6d97ec19c63287a7e140231e4214969d0eac923cd7ff"
    extractStrip: 1

  nativeBuildDeps:
    # The shell helpers the actions below run; nothing is compiled.
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable `python-pyyaml-env-tag`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules"
      shell "cp -a $extracted/yaml_env_tag.py $out/share/python-modules/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-pyyaml-env-tag"
      shell "chmod +x $out/bin/python-pyyaml-env-tag"

  runtimeDeps:
    "python-pyyaml"
