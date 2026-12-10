## markdown-it-py from the official PyPI wheel, unpacked without pip.
##
## markdown-it-py is the CommonMark parser rich renders Markdown with. It
## is vendored here for `httpie`: the catalog has no from-source
## markdown-it-py yet, and building its sdist needs flit_core. Upstream's
## universal wheel (`py3-none-any`, pure Python) is therefore the
## realization, with no interface module of its own; a from-source recipe
## should replace it.
##
## Source: `markdown_it_py-4.3.0-py3-none-any.whl`, the newest release on
## PyPI. Its SHA-256 is the digest PyPI publishes for the file, and it
## matches the bytes downloaded from it.
## Verification: built in the cloud sandbox (V2), 2026-12-10, with `repro
## build --tool-provisioning=path` (reprobuild 053c9e1a) on x86_64 Linux and
## Python 3.13.12: 135 s on 4 vCPU, most of it compiling the recipe; `python3`
## renders Markdown with markdown-it-py 4.3.0 from the module root
## `python-markdown-it-py` prints, with mdurl beside it.
##
## A wheel is a zip archive, so the fetch keeps the file whole (`dataFile`)
## and the build unpacks it with the interpreter's own `zipfile` module, as
## `python-msgspec` does. The module root `python-markdown-it-py` prints
## holds the package and its `.dist-info` metadata.
##
## Prior art: Nixpkgs `python3Packages.markdown-it-py` (4.2.0 from GitHub,
## flit-core; dependency mdurl; optional `linkify`, `plugins` and others)
## and Spack `py-markdown-it-py` (4.2.0, flit-core; variant `linkify`, off
## by default). This wheel has `linkify` off, as both defaults are.

import repro_project_dsl

const
  MarkdownItPyVersion* = "4.3.0"
  MarkdownItPyWheelUrl* =
    "https://files.pythonhosted.org/packages/c9/31/5f0ac2f1a1c67423c995c731a11cd4ad05d081a2be969d74f868bdb9cc70/markdown_it_py-4.3.0-py3-none-any.whl"
  MarkdownItPyWheelSha256* =
    "7aa1511a46c39138de78d9eba92ce47e63124d8003fc98b3a351909e04239efa"

package pythonMarkdownItPySource:
  versions:
    "4.3.0":
      sourceRevision = MarkdownItPyVersion
      sourceUrl = MarkdownItPyWheelUrl
      sourceRepository = "https://github.com/executablebooks/markdown-it-py"

  fetch:
    url: MarkdownItPyWheelUrl
    sha256: MarkdownItPyWheelSha256
    dataFile: true

  nativeBuildDeps:
    ## Unpacks the wheel; nothing is compiled or imported.
    "python3 >=3.9"
    "sh"
    "mkdir"
    "rm"
    "chmod"

  executable `python-markdown-it-py`:
    build:
      shell "rm -rf $out/share/python-modules && mkdir -p $out/bin $out/share/python-modules"
      shell "python3 -m zipfile -e $extracted/source $out/share/python-modules"
      shell "test -f $out/share/python-modules/markdown_it/__init__.py && " &
        "test -f $out/share/python-modules/markdown_it_py-4.3.0.dist-info/METADATA"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-markdown-it-py"
      shell "chmod +x $out/bin/python-markdown-it-py"

  runtimeDeps:
    ## The modules it imports, each a catalog package of its own.
    "python-mdurl"
