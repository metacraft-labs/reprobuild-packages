## git-secret -- git-secret, which keeps files in a git repository encrypted
## with the GnuPG keys of the people allowed to read them, run as
## `git secret` (https://github.com/sobolevn/git-secret).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream's
## releases carry no archive of the program (its release job publishes only
## distribution packages), so this definition declares no archive
## realization. The source recipe `packages/source/git-secret`
## (`gitSecretSource`) builds 0.5.0 from the release's source archive; the
## script needs bash, git, gpg and gawk at run time.

import repro_project_dsl

package `git-secret`:
  discard
