## vifm -- a curses file manager with Vim-like modes, key bindings and
## command line (https://vifm.info).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## It declares no release-archive realization: for 0.14.5 the only Linux
## x86_64 binary upstream publishes is an AppImage
## (`vifm-v0.14.5-x86_64.AppImage`), not an archive a `tarball` arm can
## unpack, and its other binaries are Windows builds. The from-source
## realization, at the same version, is `packages/source/vifm`. Without a
## realization selected, a profile naming `vifm` is realized from the host
## (PATH) or reported missing.

import repro_project_dsl

package vifm:
  discard
