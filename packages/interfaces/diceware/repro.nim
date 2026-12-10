## diceware -- diceware, a passphrase generator using word lists and a
## cryptographically secure random source.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes only a Python source distribution, no prebuilt archives, so
## this definition declares no archive realization; the catalog's source
## recipe (packages/source/diceware) builds it. Nixpkgs carries the package
## as the attribute `diceware`.

import repro_project_dsl

package diceware:
  discard
