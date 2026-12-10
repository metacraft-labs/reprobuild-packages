## passage -- passage, the password store that keeps each secret in an
## age-encrypted file (a fork of password-store, `pass`, with age in place of
## GnuPG; https://github.com/FiloSottile/passage).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no built release, only git tags of the script, so this
## definition declares no archive realization. The source recipe
## `packages/source/passage` (`passageSource`) installs the script of
## 1.7.4a2 from its tag; it needs bash, age and GNU getopt at run time.

import repro_project_dsl

package passage:
  discard
