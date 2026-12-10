## swaks -- Swiss Army Knife for SMTP, a scriptable SMTP transaction tester
## (jetmore.org/john/code/swaks).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source tarballs of a single Perl program and no prebuilt
## realization: `packages/source/swaks` installs it from source. nixpkgs
## carries it as the attribute `swaks`.

import repro_project_dsl

package swaks:
  discard
