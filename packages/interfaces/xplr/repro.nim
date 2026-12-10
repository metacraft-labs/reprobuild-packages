## xplr -- a hackable, minimal terminal file explorer configured in Lua
## (https://github.com/sayanarijit/xplr).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## It declares no release-archive realization yet. Upstream does publish a
## Linux x86_64 archive for 1.2.2 (`xplr-linux.tar.gz`, with a `.sha256`
## beside it), but that binary is dynamically linked against glibc and
## needs GLIBC_2.39 and `/lib64/ld-linux-x86-64.so.2`; the archive name
## carries neither the version nor the libc, and the `tarball` arm has no
## way to state the host glibc it requires. The Linux release-archive arms
## in this catalog are static builds. The from-source realization, at the
## same version, is `packages/source/xplr`. Without a realization selected,
## a profile naming `xplr` is realized from the host (PATH) or reported
## missing.

import repro_project_dsl

package xplr:
  discard
