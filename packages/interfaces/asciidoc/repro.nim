## asciidoc -- AsciiDoc (asciidoc-py), the text document processor that
## turns AsciiDoc text into HTML and DocBook.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its source
## recipe, `packages/source/asciidoc`, builds upstream's PyPI release.
## This definition declares no archive realization: upstream publishes no
## Linux x86_64 binary, only a pure Python sdist and wheel. nixpkgs names the
## package `asciidoc`.

import repro_project_dsl

package asciidoc:
  discard
