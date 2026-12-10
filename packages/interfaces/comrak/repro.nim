## comrak -- the CommonMark and GitHub Flavored Markdown parser and
## formatter written in Rust, and its `comrak` command.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under `packages/source/comrak`
## builds it, and the nixpkgs attribute of the same name is `comrak`.
## No prebuilt binary archive is pinned.

import repro_project_dsl

package comrak:
  discard
