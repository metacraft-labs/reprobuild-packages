## meli -- a terminal mail client (meli-email.org).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
## `packages/source/meli` builds it from source. nixpkgs carries it as the
## attribute `meli`.
##
## This definition declares no prebuilt realization. Upstream does attach a
## Linux x86_64 executable to its 0.9.0 release
## (`meli-linux-amd64-0.9.0.zip`), but that executable needs glibc 2.39 and
## the host's nettle, hogweed and GMP shared libraries, and the archive
## records no executable mode for it, so it is not a realization that runs
## on its own.

import repro_project_dsl

package meli:
  discard
