## tzdata Python package sourced from the official PyPI release.
##
## The IANA time zone database (release 2026f) as Python package resources,
## which python-dateutil (and the standard `zoneinfo` module) read when a zone
## is not in the system's zoneinfo directory. The sdist's `src/tzdata` tree is
## copied as-is, without pip. It is data plus empty package markers, so it
## needs no particular Python version.
##
## The sha256 is the digest PyPI publishes for this sdist; it matched the bytes
## downloaded on 2026-12-10. Built in the cloud sandbox (V2) on 2026-12-10: a
## `repro build` of this recipe with `--tool-provisioning=path`, then an import
## of its modules from the root its command prints.
##
## Prior art: nixpkgs `pkgs/development/python-modules/tzdata/default.nix` at
## afcc6a9 packages 2026.6, the release pinned here, and Spack's
## `repos/spack_repo/builtin/packages/py_tzdata/package.py` at 6421b5b packages
## 2026.1; neither has run-time dependencies or options.

import repro_project_dsl

package pythonTzdataSource:
  versions:
    "2026.6":
      sourceRevision = "2026.6"
      sourceUrl = "https://files.pythonhosted.org/packages/7a/29/6a1391d31cd00ff9e927215a224a880e1e84e826b64ba80a499e51c074d8/tzdata-2026.6.tar.gz"
      sourceRepository = "https://github.com/python/tzdata"

  fetch:
    url: "https://files.pythonhosted.org/packages/7a/29/6a1391d31cd00ff9e927215a224a880e1e84e826b64ba80a499e51c074d8/tzdata-2026.6.tar.gz"
    sha256: "85d2cd9c09f81f0bb29db27759fc83af4f1e620efb814f8c5bf8b4cc4feece6d"
    extractStrip: 1

  nativeBuildDeps:
    # The shell helpers the actions below run; nothing is compiled.
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable `python-tzdata`:
    build:
      shell "mkdir -p $out/bin $out/share/python-modules"
      shell "cp -a $extracted/src/tzdata $out/share/python-modules/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-tzdata"
      shell "chmod +x $out/bin/python-tzdata"

  runtimeDeps:
    discard
