## carapace -- carapace, the multi-shell argument completion engine
## (carapace-bin) for bash, zsh, fish, nushell and others.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This
## definition declares no realization yet: a profile naming it is realized
## from the host (PATH) or reported missing. The Nix contribution catalog can
## map the nixpkgs attribute `carapace` to this name.
##
## There is no source recipe yet. Upstream's build runs `go generate
## ./cmd/carapace` before `go build`: the completer registry and the macro
## table it writes are not committed, and the command does not compile
## without them (nixpkgs runs it in `preBuild`). The catalog's Go
## constructor has no step between the module download and the build, and
## the source tree is read-only during the build.
##
## Upstream publishes Linux x86_64 release binaries (GoReleaser archives with
## a `checksums.txt` on the GitHub release). They are not pinned here: an
## archive arm needs a digest taken from upstream's published checksums or
## from bytes downloaded and checked, and neither was available when this
## identity was added.

import repro_project_dsl

package carapace:
  discard
