## Docutils, the Python documentation utilities, from the official PyPI sdist.
##
## Docutils turns reStructuredText into HTML, LaTeX, man pages, ODT and XML.
## Its `rst2man` and `rst2html` front ends build the manual pages and the
## documentation of many other projects, so it is a build tool of their
## source recipes as much as a desktop application.
##
## Docutils 0.23.1 is pure Python and needs only the standard library at run
## time (Pillow and Pygments are optional: image sizing and code
## highlighting). The build copies the sdist's `docutils` package into
## `share/python-modules` and writes one launcher per console script that
## upstream's `pyproject.toml` declares (`[project.scripts]`): `docutils` and
## the ten `rst2*` front ends. A launcher puts the module root first on
## `PYTHONPATH` and runs its entry point with the `python3` on `PATH`, the
## arrangement of the catalog's `meson` recipe. It runs `python3 -P`, which
## keeps the working directory off `sys.path` (so a `docutils` directory
## where the tool runs cannot shadow the package), and it drops any empty
## entry from `sys.path`. `-P` needs Python 3.11, so the recipe requires
## that rather than upstream's 3.9.
## The caller's `PYTHONPATH` follows the module root without its empty
## entries (a leading, trailing or doubled `:`), each of which would put the
## working directory on `sys.path` ahead of the standard library.
## `python-docutils` prints the module root, like the catalog's other pure
## Python modules, for recipes that assemble an interpreter with Docutils in
## it.
##
## Prior art: nixpkgs (`pkgs/development/python-modules/docutils`) and Spack
## (`py-docutils`) build a wheel with flit-core and install it with pip. This
## catalog has neither flit-core nor a wheel installer, and the wheel of
## this pure Python sdist installs exactly the `docutils` package and the
## console scripts above, so the recipe copies the package instead. Both
## also link `rst2html.py`-style names to suffix-less ones; Docutils 0.21
## stopped shipping `.py` scripts, so there is nothing to link. Neither
## exposes a build option to mirror.
##
## Digest: the SHA-256 that PyPI publishes for `docutils-0.23.1.tar.gz`; the
## bytes downloaded from files.pythonhosted.org on 2026-12-10 hash to it.
## Status: built in the cloud sandbox (V2).

import repro_project_dsl

const
  DocutilsVersion* = "0.23.1"
  DocutilsSourceUrl* =
    "https://files.pythonhosted.org/packages/aa/ff/f2b6db8d41a56842f480de6ee43f5112f5b40981d99327d3733731b1c376/docutils-0.23.1.tar.gz"
  DocutilsSourceHash* =
    "8a83ac8810e41228b6f20e96a183abd2460a1757f78e2603e3d4b31fe7d29622"
  DocutilsSourceRepository* = "https://sourceforge.net/p/docutils/code/"
  DocutilsModuleRoot* = "share/python-modules"
  DocutilsConsoleScripts* = [
    # `[project.scripts]` of the sdist's pyproject.toml: (command, module,
    # entry point).
    ("docutils", "docutils.__main__", "main"),
    ("rst2html", "docutils.core", "rst2html"),
    ("rst2html4", "docutils.core", "rst2html4"),
    ("rst2html5", "docutils.core", "rst2html5"),
    ("rst2latex", "docutils.core", "rst2latex"),
    ("rst2man", "docutils.core", "rst2man"),
    ("rst2odt", "docutils.core", "rst2odt"),
    ("rst2pseudoxml", "docutils.core", "rst2pseudoxml"),
    ("rst2s5", "docutils.core", "rst2s5"),
    ("rst2xetex", "docutils.core", "rst2xetex"),
    ("rst2xml", "docutils.core", "rst2xml"),
  ]

proc docutilsLauncher*(command, module, entry: string): string =
  ## The shell action that writes `$out/bin/<command>`: a POSIX `sh`
  ## launcher that runs `<module>:<entry>` the way a console script would,
  ## with `<command>` as `sys.argv[0]`.
  "printf '%s\\n' '#!/bin/sh' " &
    "'MODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../" &
    DocutilsModuleRoot & "\" && pwd)' " &
    "'CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; " &
    "do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)' " &
    "'PYTHONPATH=\"$MODULE_ROOT$CALLER_PYTHONPATH\" exec python3 -P -c " &
    "\"import sys; sys.path[:] = [p for p in sys.path if p]; " &
    "del sys.argv[0]; from " & module & " import " & entry &
    " as main; sys.exit(main())\" " & command & " \"$@\"' > $out/bin/" &
    command & " && chmod +x $out/bin/" & command

package pythonDocutilsSource:
  versions:
    "0.23.1":
      sourceRevision = DocutilsVersion
      sourceUrl = DocutilsSourceUrl
      sourceRepository = DocutilsSourceRepository

  fetch:
    url: DocutilsSourceUrl
    sha256: DocutilsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The copy and the launchers need a shell and three file utilities;
    ## nothing is compiled.
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable `python-docutils`:
    ## The module root, for recipes that assemble an interpreter. Carries
    ## the build: the package copy and every launcher below.
    build:
      shell "mkdir -p $out/bin $out/" & DocutilsModuleRoot
      shell "cp -a $extracted/docutils $out/" & DocutilsModuleRoot & "/"
      shell "printf '#!/bin/sh\nMODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../share/python-modules\" && pwd)\necho \"$MODULE_ROOT\"\n' > $out/bin/python-docutils"
      shell "chmod +x $out/bin/python-docutils"
      shell docutilsLauncher("docutils", "docutils.__main__", "main")
      shell docutilsLauncher("rst2html", "docutils.core", "rst2html")
      shell docutilsLauncher("rst2html4", "docutils.core", "rst2html4")
      shell docutilsLauncher("rst2html5", "docutils.core", "rst2html5")
      shell docutilsLauncher("rst2latex", "docutils.core", "rst2latex")
      shell docutilsLauncher("rst2man", "docutils.core", "rst2man")
      shell docutilsLauncher("rst2odt", "docutils.core", "rst2odt")
      shell docutilsLauncher("rst2pseudoxml", "docutils.core", "rst2pseudoxml")
      shell docutilsLauncher("rst2s5", "docutils.core", "rst2s5")
      shell docutilsLauncher("rst2xetex", "docutils.core", "rst2xetex")
      shell docutilsLauncher("rst2xml", "docutils.core", "rst2xml")

  executable docutils:
    ## The generic front end: `docutils --writer=html in.rst out.html`.
    discard

  executable rst2html:
    discard

  executable rst2html4:
    discard

  executable rst2html5:
    discard

  executable rst2latex:
    discard

  executable rst2man:
    discard

  executable rst2odt:
    discard

  executable rst2pseudoxml:
    discard

  executable rst2s5:
    discard

  executable rst2xetex:
    discard

  executable rst2xml:
    discard

  runtimeDeps:
    ## `requires-python = ">=3.9"` in the sdist's pyproject.toml; the
    ## launchers' `-P` needs 3.11.
    "python3 >=3.11"
