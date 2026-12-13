## txt2tags, the lightweight markup converter, from the official PyPI sdist.
##
## `txt2tags` converts one plain-text source into HTML, LaTeX, DocBook, man
## pages, Markdown, AsciiDoc, wiki dialects and more, chosen with
## `-t <target>` (`txt2tags --targets` lists them).
##
## txt2tags 3.9 is a single pure Python module, `txt2tags.py`, that needs
## only the standard library. The build copies it into `share/python-modules`
## and writes a launcher for the `txt2tags` console script
## (`txt2tags:exec_command_line`, upstream's `setup.py`). The launcher
## resolves its own path with `readlink -f`, through any symbolic links, and
## finds the module root in the tree it is installed in; it exits with
## status 127 when it was started by a name without a `/`, or that root is
## missing or holds a `:`. It puts the root first on `PYTHONPATH`, drops the
## caller's empty entries (which name the working directory), and runs the
## entry point with `python3 -P` from `PATH`, so a `txt2tags.py` where the
## tool runs cannot shadow the module: the arrangement of the catalog's
## `meson` recipe. `-P` needs Python 3.11; upstream supports 3.7.
##
## Prior art: nixpkgs (`pkgs/by-name/tx/txt2tags`) builds the GitHub tag
## with setuptools through pip and runs upstream's test suite, which the
## PyPI sdist does not carry. Spack has no txt2tags package. The catalog has
## no wheel installer, and `setup.py` (`py_modules=["txt2tags"]`) installs
## exactly the one module, so the recipe copies it. Neither exposes a build
## option to mirror.
##
## Digest: the SHA-256 that PyPI publishes for `txt2tags-3.9.tar.gz`; the
## bytes downloaded from files.pythonhosted.org on 2026-12-10 hash to it.
## Status: built in the cloud sandbox (V2).

import std/[sequtils, strutils]

import repro_project_dsl

const
  Txt2tagsVersion* = "3.9"
  Txt2tagsSourceUrl* =
    "https://files.pythonhosted.org/packages/27/17/c9cdebfc86e824e25592a20a8871225dad61b6b6c0101f4a2cb3434890dd/txt2tags-3.9.tar.gz"
  Txt2tagsSourceHash* =
    "7e4244db6a63aaa58fc17fa4cdec62b6fb89cc41d3a00ba4edaffa37f27d6746"
  Txt2tagsSourceRepository* = "https://github.com/txt2tags/txt2tags"
  Txt2tagsModuleRoot* = "share/python-modules"

proc txt2tagsLauncherLines*(command, module, entry: string): seq[string] =
  ## The lines of `bin/<command>`: it resolves its own path, checks the
  ## module root beside it and runs `<module>:<entry>` the way a console
  ## script would, with `<command>` as `sys.argv[0]`. None holds a single
  ## quote, as the install action quotes each with them.
  @[
    "#!/bin/sh",
    "case $0 in */*) ;; *) exit 127 ;; esac",
    "TXT2TAGS_SELF=$(readlink -f -- \"$0\") || exit 127",
    "[ -f \"$TXT2TAGS_SELF\" ] || exit 127",
    "case $TXT2TAGS_SELF in */bin/" & command & ") ;; *) exit 127 ;; esac",
    "TXT2TAGS_ROOT=${TXT2TAGS_SELF%/bin/" & command & "}/" &
      Txt2tagsModuleRoot,
    "case $TXT2TAGS_ROOT in *:*) exit 127 ;; /*) ;; *) exit 127 ;; esac",
    "[ -f \"$TXT2TAGS_ROOT/txt2tags.py\" ] || exit 127",
    "[ \"$TXT2TAGS_ROOT/../../bin/" & command & "\" -ef " &
      "\"$TXT2TAGS_SELF\" ] || exit 127",
    "CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; " &
      "do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)",
    "TXT2TAGS_PYTHONPATH=$TXT2TAGS_ROOT$CALLER_PYTHONPATH",
    "case $TXT2TAGS_PYTHONPATH in \"\"|:*|*:|*::*) exit 127 ;; esac",
    "PYTHONPATH=\"$TXT2TAGS_PYTHONPATH\" exec python3 -P -c " &
      "\"import sys; del sys.argv[0]; from " & module & " import " & entry &
      " as main; sys.exit(main())\" " & command & " \"$@\"",
  ]

proc txt2tagsLauncher*(command, module, entry: string): string =
  ## The shell action that writes `$out/bin/<command>`, one `printf`
  ## argument per line of `txt2tagsLauncherLines`.
  let lines = txt2tagsLauncherLines(command, module, entry)
  "printf '%s\\n' " & lines.mapIt("'" & it & "'").join(" ") &
    " > $out/bin/" & command & " && chmod +x $out/bin/" & command

package txt2tagsSource:
  versions:
    "3.9":
      sourceRevision = Txt2tagsVersion
      sourceUrl = Txt2tagsSourceUrl
      sourceRepository = Txt2tagsSourceRepository

  fetch:
    url: Txt2tagsSourceUrl
    sha256: Txt2tagsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The copy and the launcher need a shell and three file utilities;
    ## nothing is compiled.
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable txt2tags:
    build:
      shell "mkdir -p $out/bin $out/" & Txt2tagsModuleRoot
      shell "cp -a $extracted/txt2tags.py $out/" & Txt2tagsModuleRoot & "/"
      shell txt2tagsLauncher("txt2tags", "txt2tags", "exec_command_line")

  runtimeDeps:
    ## The launcher runs `python3 -P`, which needs 3.11 (upstream's setup.py
    ## has `python_requires=">=3.7"`), and `readlink`.
    "python3 >=3.11"
    "readlink"
