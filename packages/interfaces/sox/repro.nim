## sox -- the Sound eXchange command-line audio tools.
##
## `sox` converts audio between formats and applies effects (resampling,
## trimming, mixing, normalising, spectrograms); `soxi` reports an audio
## file's format, sample rate, channels, duration and comments.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It is realized
## from source by `packages/source/sox`, which builds sox_ng, the maintained
## continuation of SoX, configured to install the classic `sox` and `soxi`
## names. Neither project publishes a Linux binary archive, so no
## release-archive realization is pinned.

import repro_project_dsl

package sox:
  executable sox:
    ## `sox [global-options] [format-options] infile... outfile [effect...]`.
    discard

  executable soxi:
    ## `soxi [-V] [-t|-r|-c|-s|-d|-D|-b|-B|-p|-e|-a] <file>...`.
    discard

  library libSoxNg:
    ## `libsox_ng.so.5`, with `sox_ng.h`, `sox.h`, `sox_ng.pc` and `sox.pc`.
    discard
