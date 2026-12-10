## fswatch -- a cross-platform file change monitor, and its libfswatch
## library.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. fswatch
## (https://github.com/emcrisostomo/fswatch) prints the paths that change
## under the directories it watches, using inotify or fanotify on Linux,
## FSEvents on macOS, kqueue on the BSDs or a portable stat-based poll.
##
## `packages/source/fswatch` builds it from source. Upstream publishes only
## the source distribution tarball, so this definition declares no archive
## realization.

import repro_project_dsl

package fswatch:
  executable fswatch:
    discard

  library libfswatch:
    discard
