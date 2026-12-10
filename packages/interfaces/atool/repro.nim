## atool -- atool, the front end that packs, unpacks and lists archives of
## any format with one set of commands.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## `atool` and the six front ends upstream's install links to it: `aunpack`
## (extract), `apack` (create), `als` (list), `acat` (extract to standard
## output), `adiff` (compare two archives) and `arepack` (convert between
## formats). atool is a Perl script; for each format it runs the archiver
## that handles it (tar, gzip, bzip2, xz, zip, ...), found on PATH when it
## runs.
##
## Upstream publishes source releases only, so this definition declares no
## archive realization. The source recipe `packages/source/atool` builds it;
## without that, a profile naming it is realized from the host (PATH) or
## reported missing.

import repro_project_dsl

package atool:
  executable atool:
    discard

  executable aunpack:
    discard

  executable apack:
    discard

  executable als:
    discard

  executable acat:
    discard

  executable adiff:
    discard

  executable arepack:
    discard
