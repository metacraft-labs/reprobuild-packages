## skopeo -- inspects, copies, deletes and syncs container images and image
## repositories (podman-container-tools/skopeo, formerly containers/skopeo),
## between registries, OCI layouts, archives and container storage, without
## a daemon.
##
## ## Realizations
##
## Upstream attaches no binaries to its releases (its install notes point at
## distribution packages), so there is no release archive to pin.
## `packages/source/skopeo` builds 1.25.2 from upstream's tag, without cgo;
## that recipe is this package's realization from this catalog.

import repro_project_dsl

package skopeo:
  executable skopeo:
    discard
