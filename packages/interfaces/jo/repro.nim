## jo -- builds JSON objects and arrays from shell arguments
## (https://github.com/jpmens/jo).
##
## The canonical identity of the package. Upstream publishes source tarballs
## only, no prebuilt executables, so this definition carries no archive
## realization: `packages/source/jo` builds the `jo` command from the 1.9
## release tarball.

import repro_project_dsl

package jo:
  executable jo:
    discard
