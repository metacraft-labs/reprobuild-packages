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
## the ten `rst2*` front ends. A launcher resolves its own path with
## `readlink -f`, through any symbolic links, and finds the module root in
## the tree it is installed in; it exits with status 127 when it was
## started by a name without a `/`, or that root is missing or holds a `:`.
## It puts the root first on `PYTHONPATH`, drops the caller's empty entries
## (which name the working directory), and runs its entry point with
## `python3 -P` from `PATH`, so a `docutils` directory where the tool runs
## cannot shadow the package: the arrangement of the catalog's `meson`
## recipe. `-P` needs Python 3.11; upstream supports 3.9. `python-docutils`
## prints the module root, like the catalog's other pure Python modules,
## for recipes that assemble an interpreter with Docutils in it.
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

import std/[sequtils, strutils]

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

proc docutilsLauncherLines*(command, module, entry: string): seq[string] =
  ## The lines of `bin/<command>`: it resolves its own path, checks the
  ## module root beside it and runs `<module>:<entry>` the way a console
  ## script would, with `<command>` as `sys.argv[0]`. None holds a single
  ## quote, as the install action quotes each with them.
  @[
    "#!/bin/sh",
    "case $0 in */*) ;; *) exit 127 ;; esac",
    "DOCUTILS_SELF=$(readlink -f -- \"$0\") || exit 127",
    "[ -f \"$DOCUTILS_SELF\" ] || exit 127",
    "case $DOCUTILS_SELF in */bin/" & command & ") ;; *) exit 127 ;; esac",
    "DOCUTILS_ROOT=${DOCUTILS_SELF%/bin/" & command & "}/" &
      DocutilsModuleRoot,
    "case $DOCUTILS_ROOT in *:*) exit 127 ;; /*) ;; *) exit 127 ;; esac",
    "[ -d \"$DOCUTILS_ROOT/docutils\" ] || exit 127",
    "[ \"$DOCUTILS_ROOT/../../bin/" & command & "\" -ef " &
      "\"$DOCUTILS_SELF\" ] || exit 127",
    "CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; " &
      "do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)",
    "DOCUTILS_PYTHONPATH=$DOCUTILS_ROOT$CALLER_PYTHONPATH",
    "case $DOCUTILS_PYTHONPATH in \"\"|:*|*:|*::*) exit 127 ;; esac",
    "PYTHONPATH=\"$DOCUTILS_PYTHONPATH\" exec python3 -P -c " &
      "\"import sys; del sys.argv[0]; from " & module & " import " & entry &
      " as main; sys.exit(main())\" " & command & " \"$@\"",
  ]

proc docutilsLauncher*(command, module, entry: string): string =
  ## The shell action that writes `$out/bin/<command>`, one `printf`
  ## argument per line of `docutilsLauncherLines`.
  let lines = docutilsLauncherLines(command, module, entry)
  "printf '%s\\n' " & lines.mapIt("'" & it & "'").join(" ") &
    " > $out/bin/" & command & " && chmod +x $out/bin/" & command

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
    ## The launchers run `python3 -P`, which needs 3.11 (the sdist's
    ## pyproject.toml has `requires-python = ">=3.9"`), and `readlink`.
    "python3 >=3.11"
    "readlink"
