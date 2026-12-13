## AsciiDoc (asciidoc-py), the text document processor, from the official
## PyPI sdist.
##
## `asciidoc` turns AsciiDoc text into HTML (the `html5`, `xhtml11` and
## `html4` backends) and DocBook (`docbook45`, `docbook5`). Many projects
## write their manual pages and guides in it, so it is a documentation
## build tool of their source recipes as well as a desktop application.
## Upstream's experimental `latex` backend fails on every document in this
## release: the source-block configuration defines no style for it.
##
## AsciiDoc 10.2.1 is pure Python and needs only the standard library. The
## build copies the sdist's `asciidoc` package, which carries its
## configuration, filters and stylesheets under `asciidoc/resources`, into
## `share/python-modules`, and writes a launcher for the `asciidoc` console
## script (`asciidoc.asciidoc:cli`, upstream's `setup.py`). The launcher
## resolves its own path with `readlink -f`, through any symbolic links, and
## finds the module root in the tree it is installed in; it exits with
## status 127 when it was started by a name without a `/`, or that root is
## missing or holds a `:`. It puts the root first on `PYTHONPATH`, drops the
## caller's empty entries (which name the working directory), and runs the
## entry point with `python3 -P` from `PATH`, so an `asciidoc` directory
## where the tool runs cannot shadow the package: the arrangement of the
## catalog's `meson` recipe. `-P` needs Python 3.11; upstream supports 3.5.
##
## Upstream's other console script, `a2x`, is not published: it drives the
## DocBook toolchain (xsltproc and the DocBook XSL stylesheets, then dblatex,
## FOP, w3m or lynx per output format), which this recipe does not provide.
## The `a2x` module itself is part of the copied package.
##
## Source blocks (`[source,<language>]`) run a highlighter found on `PATH`:
## GNU source-highlight by default (the catalog's `source-highlight`), or
## `highlight` or Pygments' `pygmentize` when the `source-highlighter`
## attribute names one. With none, the HTML backends emit the block empty
## and warn "no output from filter". Like nixpkgs' default build, this
## recipe does not make a highlighter a run-time dependency.
##
## Prior art: nixpkgs (`pkgs/by-name/as/asciidoc`) builds the GitHub tag
## with setuptools through pip, regenerates the man pages with `a2x`, and
## pins `a2x` to xsltproc, xmllint and the DocBook catalogs. Its
## `enableStandardFeatures`, `enableExtraPlugins` and per-filter switches
## (graphviz, LaTeX, music, ditaa, mscgen, diag, qrcode, matplotlib,
## aafigure filters; deck.js and ODF backends) all default to off, and this
## recipe is that default configuration without `a2x`. Spack (`asciidoc`)
## builds 10.x with pip and setuptools and adds libxml2, libxslt and the
## DocBook XML and XSL packages for `a2x`. The catalog has no wheel
## installer, and `setup.py`'s `find_packages` with `include_package_data`
## installs exactly the `asciidoc` package directory of this sdist (its
## MANIFEST.in selects the same resources), so the recipe copies it.
##
## Digest: the SHA-256 that PyPI publishes for `asciidoc-10.2.1.tar.gz`; the
## bytes downloaded from files.pythonhosted.org on 2026-12-10 hash to it.
## Status: built in the cloud sandbox (V2).

import std/[sequtils, strutils]

import repro_project_dsl

const
  AsciidocVersion* = "10.2.1"
  AsciidocSourceUrl* =
    "https://files.pythonhosted.org/packages/1d/e7/315a82f2d256e9270977aa3c15e8fe281fd7c40b8e2a0b97e0cb61ca8fa0/asciidoc-10.2.1.tar.gz"
  AsciidocSourceHash* =
    "d9f13c285981b3c7eb660d02ca0a2779981e88d48105de81bb40445e60dddb83"
  AsciidocSourceRepository* = "https://github.com/asciidoc-py/asciidoc-py"
  AsciidocModuleRoot* = "share/python-modules"

proc asciidocLauncherLines*(command, module, entry: string): seq[string] =
  ## The lines of `bin/<command>`: it resolves its own path, checks the
  ## module root beside it and runs `<module>:<entry>` the way a console
  ## script would, with `<command>` as `sys.argv[0]`. None holds a single
  ## quote, as the install action quotes each with them.
  @[
    "#!/bin/sh",
    "case $0 in */*) ;; *) exit 127 ;; esac",
    "ASCIIDOC_SELF=$(readlink -f -- \"$0\") || exit 127",
    "[ -f \"$ASCIIDOC_SELF\" ] || exit 127",
    "case $ASCIIDOC_SELF in */bin/" & command & ") ;; *) exit 127 ;; esac",
    "ASCIIDOC_ROOT=${ASCIIDOC_SELF%/bin/" & command & "}/" &
      AsciidocModuleRoot,
    "case $ASCIIDOC_ROOT in *:*) exit 127 ;; /*) ;; *) exit 127 ;; esac",
    "[ -d \"$ASCIIDOC_ROOT/asciidoc\" ] || exit 127",
    "[ \"$ASCIIDOC_ROOT/../../bin/" & command & "\" -ef " &
      "\"$ASCIIDOC_SELF\" ] || exit 127",
    "CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; " &
      "do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)",
    "ASCIIDOC_PYTHONPATH=$ASCIIDOC_ROOT$CALLER_PYTHONPATH",
    "case $ASCIIDOC_PYTHONPATH in \"\"|:*|*:|*::*) exit 127 ;; esac",
    "PYTHONPATH=\"$ASCIIDOC_PYTHONPATH\" exec python3 -P -c " &
      "\"import sys; del sys.argv[0]; from " & module & " import " & entry &
      " as main; sys.exit(main())\" " & command & " \"$@\"",
  ]

proc asciidocLauncher*(command, module, entry: string): string =
  ## The shell action that writes `$out/bin/<command>`, one `printf`
  ## argument per line of `asciidocLauncherLines`.
  let lines = asciidocLauncherLines(command, module, entry)
  "printf '%s\\n' " & lines.mapIt("'" & it & "'").join(" ") &
    " > $out/bin/" & command & " && chmod +x $out/bin/" & command

package asciidocSource:
  versions:
    "10.2.1":
      sourceRevision = AsciidocVersion
      sourceUrl = AsciidocSourceUrl
      sourceRepository = AsciidocSourceRepository

  fetch:
    url: AsciidocSourceUrl
    sha256: AsciidocSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The copy and the launcher need a shell and three file utilities;
    ## nothing is compiled.
    "sh"
    "mkdir"
    "cp"
    "chmod"

  executable asciidoc:
    build:
      shell "mkdir -p $out/bin $out/" & AsciidocModuleRoot
      shell "cp -a $extracted/asciidoc $out/" & AsciidocModuleRoot & "/"
      shell asciidocLauncher("asciidoc", "asciidoc.asciidoc", "cli")

  runtimeDeps:
    ## The launcher runs `python3 -P`, which needs 3.11 (upstream's setup.py
    ## has `python_requires='>=3.5.0'`), and `readlink`.
    "python3 >=3.11"
    "readlink"
