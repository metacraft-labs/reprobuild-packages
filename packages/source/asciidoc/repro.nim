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
## script (`asciidoc.asciidoc:cli`, upstream's `setup.py`). The launcher puts
## the module root first on `PYTHONPATH` and runs the entry point with the
## `python3` on `PATH`, the arrangement of the catalog's `meson` recipe. It
## runs `python3 -P`, which keeps the working directory off `sys.path` (so
## an `asciidoc` directory where the tool runs cannot shadow the package),
## and it drops any empty entry from `sys.path`. `-P` needs Python 3.11, so
## the recipe requires that rather than upstream's 3.5.
## The caller's `PYTHONPATH` follows the module root without its empty
## entries (a leading, trailing or doubled `:`), each of which would put the
## working directory on `sys.path` ahead of the standard library.
##
## Upstream's other console script, `a2x`, is not published: it drives the
## DocBook toolchain (xsltproc and the DocBook XSL stylesheets, then dblatex,
## FOP, w3m or lynx per output format), which this recipe does not provide.
## The `a2x` module itself is part of the copied package.
##
## Source blocks (`[source,<language>]`) run a highlighter found on `PATH`:
## GNU source-highlight by default (the catalog has no recipe for it), or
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

import repro_project_dsl

const
  AsciidocVersion* = "10.2.1"
  AsciidocSourceUrl* =
    "https://files.pythonhosted.org/packages/1d/e7/315a82f2d256e9270977aa3c15e8fe281fd7c40b8e2a0b97e0cb61ca8fa0/asciidoc-10.2.1.tar.gz"
  AsciidocSourceHash* =
    "d9f13c285981b3c7eb660d02ca0a2779981e88d48105de81bb40445e60dddb83"
  AsciidocSourceRepository* = "https://github.com/asciidoc-py/asciidoc-py"
  AsciidocModuleRoot* = "share/python-modules"

proc asciidocLauncher*(command, module, entry: string): string =
  ## The shell action that writes `$out/bin/<command>`: a POSIX `sh`
  ## launcher that runs `<module>:<entry>` the way a console script would,
  ## with `<command>` as `sys.argv[0]`.
  "printf '%s\\n' '#!/bin/sh' " &
    "'MODULE_ROOT=$(CDPATH= cd -- \"$(dirname -- \"$0\")/../" &
    AsciidocModuleRoot & "\" && pwd)' " &
    "'CALLER_PYTHONPATH=$(IFS=:; set -f; for e in ${PYTHONPATH-}; " &
    "do [ -z \"$e\" ] || printf \":%s\" \"$e\"; done)' " &
    "'PYTHONPATH=\"$MODULE_ROOT$CALLER_PYTHONPATH\" exec python3 -P -c " &
    "\"import sys; sys.path[:] = [p for p in sys.path if p]; " &
    "del sys.argv[0]; from " & module & " import " & entry &
    " as main; sys.exit(main())\" " & command & " \"$@\"' > $out/bin/" &
    command & " && chmod +x $out/bin/" & command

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
    ## `python_requires='>=3.5.0'` in upstream's setup.py; the launcher's
    ## `-P` needs 3.11.
    "python3 >=3.11"
