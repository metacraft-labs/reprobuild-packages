## ugrep -- ugrep, the fast grep-compatible file searcher with an
## interactive query UI, which also searches inside compressed files and
## archives.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no Linux x86_64 binary, so this definition declares no archive
## realization. The from-source realization is `packages/source/ugrep`;
## otherwise a profile naming it is realized from the host (PATH) or
## reported missing.

import repro_project_dsl

package ugrep:
  discard
