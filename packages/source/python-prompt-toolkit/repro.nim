## prompt_toolkit, the Python library for interactive command lines, from its
## PyPI sdist.
##
## xonsh's interactive shell is built on it. The package is pure Python with
## one run-time dependency, wcwidth (`prompt_toolkit/utils.py` imports it
## when the package is imported), which is the catalog's `python-wcwidth`.
## Like the catalog's other pure-Python modules (python-markupsafe), this
## realization copies the `src/prompt_toolkit` package out of the sdist and
## publishes the module root through a `python-prompt-toolkit` command.
##
## `prompt_toolkit.__version__` and `VERSION` are read from the installed
## distribution's metadata (`importlib.metadata.version`), which a copied
## package does not have, so reading them would raise
## `PackageNotFoundError`. The build writes the release's version in place of
## that lookup, the same substitution Nixpkgs makes in its `postPatch`, and
## fails when the line is no longer there. Consumers that copy only the
## package directory keep a working version that way.
##
## Nixpkgs (`python3Packages.prompt-toolkit`, 3.0.53) builds the same release
## with setuptools against wcwidth; Spack (`py-prompt-toolkit`, newest
## 3.0.52) depends on `py-wcwidth` for build and run. Neither exposes a build
## option.
##
## Digest: the SHA-256 PyPI publishes for `prompt_toolkit-3.0.53.tar.gz`,
## checked against the bytes downloaded on 2026-12-10. Built in the cloud
## sandbox (V2).

import repro_project_dsl

const
  PromptToolkitVersion* = "3.0.53"
  PromptToolkitSourceUrl* =
    "https://files.pythonhosted.org/packages/7d/ea/39b988c938f75cb75d7045b5c69f8bfed47ee2152c8837fb403de29d6fb8/prompt_toolkit-3.0.53.tar.gz"
  PromptToolkitSourceHash* =
    "9ec8a0ad96d5c56148b3f914aa79c1564c3fde5d2e6b876e7bc327e353cf8fa6"
  PromptToolkitSourceRepository* =
    "https://github.com/prompt-toolkit/python-prompt-toolkit"
  PromptToolkitModuleRoot* = "share/python-modules"
  PromptToolkitVersionLookup* = "metadata.version(\"prompt_toolkit\")"
  PromptToolkitNativeBuildDeps* = [
    "sh",
    "mkdir",
    "cp",
    "grep",
    "sed",
    "chmod",
  ]
  PromptToolkitRuntimeDeps* = [
    "python-wcwidth",
  ]

const PromptToolkitInit =
  "$out/" & PromptToolkitModuleRoot & "/prompt_toolkit/__init__.py"

package pythonPromptToolkitSource:
  versions:
    "3.0.53":
      sourceRevision = PromptToolkitVersion
      sourceUrl = PromptToolkitSourceUrl
      sourceRepository = PromptToolkitSourceRepository

  fetch:
    url: PromptToolkitSourceUrl
    sha256: PromptToolkitSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "mkdir"
    "cp"
    # Check for and replace the metadata lookup of the version.
    "grep"
    "sed"
    "chmod"

  executable `python-prompt-toolkit`:
    build:
      shell "mkdir -p $out/bin $out/" & PromptToolkitModuleRoot
      shell "cp -a $extracted/src/prompt_toolkit $out/" &
        PromptToolkitModuleRoot & "/"
      shell "grep -qF '" & PromptToolkitVersionLookup & "' " &
        PromptToolkitInit & " || { echo 'prompt_toolkit no longer reads " &
        "its version from metadata.version; revisit this step' >&2; exit 1; }"
      shell "sed -i 's|" & PromptToolkitVersionLookup & "|\"" &
        PromptToolkitVersion & "\"|' " & PromptToolkitInit
      shell "grep -qF 'version = \"" & PromptToolkitVersion & "\"' " &
        PromptToolkitInit
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-prompt-toolkit"
      shell "chmod +x $out/bin/python-prompt-toolkit"

  runtimeDeps:
    "python-wcwidth"
