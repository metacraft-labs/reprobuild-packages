## datamash -- GNU datamash, numeric, textual and statistical operations on
## the columns of text files and pipelines (`datamash mean 2`,
## `datamash -g 1 sum 3`, `datamash transpose`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes source releases only (https://ftp.gnu.org/gnu/datamash/), no
## binaries, so this definition declares no archive realization. The source
## recipe `packages/source/datamash` builds the 1.9 release, which installs
## the `datamash` and `decorate` commands.

import repro_project_dsl

package datamash:
  discard
