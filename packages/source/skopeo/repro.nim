## `skopeo` from source: the container image and registry tool, as one
## cgo-free executable.
##
## ## What the version pins
##
## skopeo 1.25.2, upstream's latest release, from its tag archive. The
## repository moved from `containers/skopeo` to
## `podman-container-tools/skopeo` (the old URL redirects) and the Go module
## is now `go.podman.io/skopeo`; the command lives at `./cmd/skopeo`.
##
## The digest is of the tag archive's bytes. GitHub's archive endpoint did
## not answer the sandbox this recipe was written in, so the archive was
## reproduced from the `v1.25.2` tag (commit
## bd981d14098835b559d02e7ca46d2a9696490e12) with
## `git archive --format=tar --prefix=skopeo-1.25.2/ v1.25.2 | gzip -cn`,
## the way GitHub makes it. Its SHA-256 is the one below, and it equals the
## SHA-256 Homebrew's `skopeo` formula records for this same URL, computed
## over the archive GitHub served (2026-12-10). Upstream publishes no
## checksum of its own.
##
## Built in the cloud sandbox (V2): a path-mode `repro build` with Go 1.26.10,
## its fetch step given the reproduced archive and checking it against the
## digest below, made a static executable whose `skopeo --version` reports
## `skopeo version 1.25.2`; its `skopeo inspect` read an OCI image layout
## made by the umoci recipe's build.
##
## ## How it is built
##
## Without cgo, which is upstream's own `DISABLE_CGO=1` configuration of its
## Makefile, with the build tags that keep every C library out:
##
## * `containers_image_openpgp`: signatures are verified with a pure-Go
##   OpenPGP implementation instead of `gpgme` and its `libassuan` and
##   `libgpg-error` companions;
## * `exclude_graphdriver_btrfs`: the btrfs storage driver needs the btrfs
##   headers and cgo;
## * `exclude_graphdriver_devicemapper`: the devicemapper driver needed
##   `libdevmapper`. The vendored storage library no longer has that driver,
##   so the tag changes nothing today; it is kept so an older or newer tree
##   cannot bring the dependency back silently.
##
## The overlay and vfs storage drivers build without cgo and remain. The
## version is a constant in `version/version.go`, so no link flag stamps it,
## and upstream's `bin/skopeo` target passes none that matter here (its one
## `-X` names a library directory for the Sequoia signing backend, which
## needs cgo). `go.mod` declares `go 1.26.0`, a minimum toolchain.
##
## Prior art, and where this recipe departs from it. Nixpkgs
## (`pkgs/by-name/sk/skopeo/package.nix`, also 1.25.2) runs upstream's
## `make bin/skopeo docs` WITH cgo, linking `gpgme`, `lvm2` and
## `btrfs-progs`, installs the man pages, shell completions and
## `default-policy.json`, and wraps the program with `fuse-overlayfs` on
## PATH. Spack (`skopeo/package.py`, still at 0.1.40) also builds with
## `gpgme`, `libassuan`, `libgpg-error` and `lvm2`, and rewrites the
## `/etc/containers/` paths in the vendored libraries to its install
## prefix. This recipe builds the cgo-free configuration instead, so it
## needs no C toolchain or C libraries, and it keeps upstream's
## `/etc/containers/` paths, which the operating system provides
## (`policy.json`, `registries.conf`). Neither prior art exposes a build
## option (no Spack variants, no Nixpkgs override flags) beyond the C
## libraries this configuration leaves out, so the recipe has none. Man
## pages, completions and the default policy are not installed: the Go
## shape installs executables only.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball, verified by `go mod download`; see
## `go_package`'s docstring and `packages/source/shfmt`. Upstream also
## commits a `vendor/` tree; the Go shape builds with `-mod=mod` from its
## own verified module cache instead, so the vendored copies are not read.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SkopeoSourceVersion* = "1.25.2"
  SkopeoCommit* = "bd981d14098835b559d02e7ca46d2a9696490e12"
    ## The commit `refs/tags/v1.25.2` names.
  SkopeoSourceUrl* =
    "https://github.com/podman-container-tools/skopeo/archive/refs/tags/v1.25.2.tar.gz"
  SkopeoSourceSha256* =
    "d2ebe154195934908e2dd8d992bfda5dc554e1f5d8586c49b6a931fd69563d24"
  SkopeoMainPackage* = "./cmd/skopeo"
  SkopeoBuildTags* = @[
    "containers_image_openpgp",
    "exclude_graphdriver_btrfs",
    "exclude_graphdriver_devicemapper",
  ]

package skopeoSource:
  versions:
    "1.25.2":
      sourceRevision = "v" & SkopeoSourceVersion
      sourceUrl = SkopeoSourceUrl
      sourceRepository = "https://github.com/podman-container-tools/skopeo.git"

  fetch:
    url: "https://github.com/podman-container-tools/skopeo/archive/refs/tags/v1.25.2.tar.gz"
    sha256: "d2ebe154195934908e2dd8d992bfda5dc554e1f5d8586c49b6a931fd69563d24"
    # A GitHub tag archive wraps its tree in one `<repo>-<version>`
    # directory, so one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0`: a minimum, not a preference. `cgo` is off,
    # so no C compiler is involved.
    "go >=1.26"

  config:
    discard

  executable skopeo:
    discard

  build:
    setCurrentOwningPackageOverride("skopeoSource")
    try:
      let pkg = go_package(
        binaryName = "skopeo",
        mainPackage = SkopeoMainPackage,
        tags = SkopeoBuildTags,
      )
      discard pkg.executable("skopeo")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
