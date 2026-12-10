## keychain -- keychain, the front end to `ssh-agent` (and `gpg-agent`) that
## keeps one agent per user across logins and hands its environment to every
## new shell (https://github.com/danielrobbins/keychain, formerly
## funtoo/keychain).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Since 3.0.0 keychain is a Python 3 program (standard library only; the 2.x
## shell script is gone). Upstream attaches no platform binary to its
## releases, only `keychain-<version>.pyz`, a zipapp that runs wherever a
## `python3` >= 3.9 is on `PATH`, with the man page and a `SHA256SUMS`. An
## archive slice cannot bring that interpreter with it, so this definition
## declares no archive realization.
##
## There is no source recipe yet. Upstream publishes the source of 3.0.11,
## its latest release, only as the git tag (commit
## `62dfc8e710a80cc95e53d604dbf4380f2d6c4be1`), with no archive or checksum,
## and a shell recipe's build fetches its source with curl, which cannot
## fetch a git revision. The build such a recipe would run is upstream's own
## release build, `make keychain.pyz keychain.1` with python3; at run time
## keychain needs python3 >= 3.9 and OpenSSH's `ssh-agent`, `ssh-add` and
## `ssh-keygen`.

import repro_project_dsl

package keychain:
  discard
