## antimicrox -- AntiMicroX, which maps game controller buttons and axes to
## keyboard and mouse events for games without controller support.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe is `packages/source/antimicrox`; nixpkgs packages the same
## application as `antimicrox`. No archive arm is pinned here: upstream's
## Linux x86_64 binaries are an AppImage and a Debian package, not an
## archive the tarball arm can unpack into a prefix.

import repro_project_dsl

package antimicrox:
  discard
