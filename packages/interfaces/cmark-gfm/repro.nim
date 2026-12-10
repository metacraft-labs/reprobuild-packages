## cmark-gfm -- GitHub's fork of cmark with the GitHub Flavored Markdown
## extensions (tables, strikethrough, autolinks, task lists, tag filter):
## `libcmark-gfm`, `libcmark-gfm-extensions` and the `cmark-gfm` command.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/cmark-gfm`
## builds it, and the nixpkgs attribute of the same name is `cmark-gfm`.
## Upstream publishes source releases only, so no Linux binary archive is
## pinned.

import repro_project_dsl

package `cmark-gfm`:
  discard
