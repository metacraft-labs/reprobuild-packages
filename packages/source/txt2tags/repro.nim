## txt2tags, the lightweight markup converter, from the official PyPI sdist.
##
## `txt2tags` converts one plain-text source into HTML, LaTeX, DocBook, man
## pages, Markdown, AsciiDoc, wiki dialects and more, chosen with
## `-t <target>` (`txt2tags --targets` lists them).
##
## txt2tags 3.9 is a single pure Python module, `txt2tags.py`, that needs only
## the standard library. The build copies it into `share/python-modules` and
## writes a launcher for the `txt2tags` console script
## (`txt2tags:exec_command_line`, upstream's `setup.py`). The launcher
## (`module_root_launcher`) resolves its own path with `readlink -f`, through
## any symbolic links, and runs the entry point with the `python3` on `PATH`,
## from the `share/python-modules` beside the `bin` directory it is installed
## in; it exits with status 127 when it cannot confirm that tree. It runs
## `python3 -P`, so the recipe requires Python 3.11 or newer rather than
## upstream's 3.7; an older interpreter rejects `-P` and the launcher exits
## non-zero.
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

import repro_project_dsl

import ../module_root_launcher

const
  Txt2tagsVersion* = "3.9"
  Txt2tagsSourceUrl* =
    "https://files.pythonhosted.org/packages/27/17/c9cdebfc86e824e25592a20a8871225dad61b6b6c0101f4a2cb3434890dd/txt2tags-3.9.tar.gz"
  Txt2tagsSourceHash* =
    "7e4244db6a63aaa58fc17fa4cdec62b6fb89cc41d3a00ba4edaffa37f27d6746"
  Txt2tagsSourceRepository* = "https://github.com/txt2tags/txt2tags"
  Txt2tagsModuleRoot* = "share/python-modules"

proc txt2tagsLauncher*(command, module, entry: string): string =
  ## The shell action that writes `$out/bin/<command>`, a launcher that runs
  ## `<module>:<entry>` the way a console script would (see
  ## `module_root_launcher`).
  writeLauncherAction(command,
    moduleLauncherLines(command, "txt2tags.py", module, entry))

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
    ## `python_requires=">=3.7"` in upstream's setup.py; the launcher's `-P`
    ## needs 3.11.
    "python3 >=3.11"
    ## The launcher resolves its own path with `readlink`.
    "readlink"
