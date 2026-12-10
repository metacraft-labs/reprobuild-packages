## jdupes -- the duplicate file finder (codeberg.org/jbruchon/jdupes): finds
## files with identical contents and can list, delete, hard- or soft-link
## them, or have Btrfs and XFS share their blocks.
##
## The canonical identity of the package, so that profiles and data files
## name it the same way everywhere. Upstream publishes no Linux binary for
## this release, so no release archive is pinned; the from-source recipe
## `packages/source/jdupes` builds the version named here.

import repro_project_dsl

package jdupes:
  versions:
    "1.31.3":
      sourceRepository = "https://codeberg.org/jbruchon/jdupes"

  executable jdupes:
    discard
