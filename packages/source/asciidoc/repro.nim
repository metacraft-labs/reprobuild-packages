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
## (`module_root_launcher`) resolves its own path with `readlink -f`, through
## any symbolic links, and runs the entry point with the `python3` on `PATH`,
## from the `share/python-modules` beside the `bin` directory it is installed
## in; it exits with status 127 when it cannot confirm that tree. It runs
## `python3 -P`, so the recipe requires Python 3.11 or newer rather than
## upstream's 3.5; an older interpreter rejects `-P` and the launcher exits
## non-zero.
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

import ../module_root_launcher

const
  AsciidocVersion* = "10.2.1"
  AsciidocSourceUrl* =
    "https://files.pythonhosted.org/packages/1d/e7/315a82f2d256e9270977aa3c15e8fe281fd7c40b8e2a0b97e0cb61ca8fa0/asciidoc-10.2.1.tar.gz"
  AsciidocSourceHash* =
    "d9f13c285981b3c7eb660d02ca0a2779981e88d48105de81bb40445e60dddb83"
  AsciidocSourceRepository* = "https://github.com/asciidoc-py/asciidoc-py"
  AsciidocModuleRoot* = "share/python-modules"

proc asciidocLauncher*(command, module, entry: string): string =
  ## The shell action that writes `$out/bin/<command>`, a launcher that runs
  ## `<module>:<entry>` the way a console script would (see
  ## `module_root_launcher`).
  writeLauncherAction(command,
    moduleLauncherLines(command, "asciidoc", module, entry))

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
    ## The launcher resolves its own path with `readlink`.
    "readlink"
