## shellspec -- ShellSpec, the BDD unit testing framework for POSIX shells
## (shellspec/shellspec): `Describe`/`It` specs under `spec/`, run with
## `shellspec` against sh, bash, dash, ksh or zsh.
##
## The canonical identity of the package. Upstream builds no binaries; its
## release attaches `shellspec-dist.tar.gz`, the same shell sources without
## the tests, so there is no Linux x86_64 binary to pin and no archive
## realization. The from-source recipe `packages/source/shellspec` installs
## it.

import repro_project_dsl

package shellspec:
  executable shellspec:
    discard
