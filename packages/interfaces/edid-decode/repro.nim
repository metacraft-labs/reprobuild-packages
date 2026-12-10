## edid-decode -- edid-decode, the decoder for monitor EDID, DisplayID and
## CTA-861 data.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## publishes no prebuilt binaries, so this definition declares no archive
## realization: a profile naming it is realized from the host (PATH) or
## reported missing. `packages/source/edid-decode` builds it from source.
## Upstream develops it inside v4l-utils, and Nixpkgs ships it as part of its
## `v4l-utils` package.

import repro_project_dsl

package `edid-decode`:
  discard
