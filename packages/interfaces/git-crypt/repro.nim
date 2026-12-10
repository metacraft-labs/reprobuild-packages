## git-crypt -- transparent file encryption in git.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
## `packages/source/git-crypt` builds it from source.
##
## Upstream's GitHub release also carries a Linux x86_64 executable
## (`git-crypt-0.8.0-linux-x86_64`), but it is linked dynamically against the
## build host's `libcrypto.so.3` and `libstdc++.so.6`, so it runs only where
## those exact libraries are installed. This definition therefore declares no
## archive realization for it.

import repro_project_dsl

package `git-crypt`:
  discard
