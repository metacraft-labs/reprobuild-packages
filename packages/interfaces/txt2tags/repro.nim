## txt2tags -- txt2tags, the converter from one lightweight markup source
## to HTML, LaTeX, man pages, Markdown and other targets.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its source
## recipe, `packages/source/txt2tags`, builds upstream's PyPI release.
## This definition declares no archive realization: upstream publishes no
## Linux x86_64 binary, only a pure Python sdist and wheel. nixpkgs names the
## package `txt2tags`.

import repro_project_dsl

package txt2tags:
  discard
