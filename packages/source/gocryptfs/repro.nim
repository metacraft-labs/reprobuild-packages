## `gocryptfs` from source: the encrypted overlay filesystem, as pure Go.
##
## gocryptfs keeps an encrypted copy of a directory tree (one ciphertext file
## per plaintext file, names encrypted too) and mounts the plaintext view
## through FUSE. That per-file layout is what makes it suitable for folders a
## cloud client synchronises. `gocryptfs-xray` inspects the ciphertext and the
## config file without mounting (header dumps, `-dumpmasterkey`).
##
## ## What the version pins
##
## 2.7.0 (2026-11-11), upstream's newest release. The source is the release
## asset `gocryptfs_v2.7.0_src.tar.gz`: the tree at tag `v2.7.0` plus the
## `VERSION` file and the pre-rendered man pages. Upstream publishes no
## checksum file; it signs every asset instead. The SHA-256 below was computed
## over the bytes downloaded on 2026-12-10, whose detached signature verifies
## against the gocryptfs signing key (primary key fingerprint
## FFF3 E014 44FE D7C3 16A3 545A 895F 5BC1 23A0 2740). The `src-deps` asset
## carries the same tree plus a `vendor/` directory, which this build would
## not read: `go_package` downloads the module closure itself.
##
## ## How the dependency closure is pinned
##
## By the `go.sum` inside the tarball, verified by `go mod download` (see
## `go_package`'s docstring and `packages/source/shfmt`). Every module is pure
## Go. `go.mod` says `go 1.26.0`, and the `golang.org/x` modules it requires
## say the same, so Go 1.26 is the minimum toolchain.
##
## ## No cgo, no OpenSSL
##
## The only cgo in the tree is the optional OpenSSL AES-GCM backend
## (`internal/stupidgcm`, built only with `cgo && !without_openssl`).
## `go_package` builds with `CGO_ENABLED=0`, and the recipe also passes
## `-tags without_openssl`, as upstream's own `crossbuild.bash` and its static
## release binaries do. Go's AES-GCM is used instead (`-openssl auto` selects
## it), and the binaries depend on no C library. Nixpkgs
## (`pkgs/by-name/go/gocryptfs/package.nix`) and Spack (`gocryptfs`) both
## build the OpenSSL backend through cgo; this recipe deliberately follows
## upstream's release builds instead, so it needs neither a C compiler nor
## OpenSSL, and its `-version` line matches the release archive's.
##
## ## Version strings
##
## `build.bash` stamps three variables. They are spelled here the way it
## computes them for this release outside a git checkout: `GitVersion` from
## `VERSION` (`v2.7.0`), `GitVersionFuse` from `go list -m` of the go-fuse
## module (the module cache, not `vendor/`, is what this build compiles), and
## `BuildDate` as the release date, so the bytes do not depend on the day
## of the build.
##
## ## Commands
##
## `gocryptfs` and `gocryptfs-xray`, the two commands upstream's
## `make install` installs and its release archives carry. Nixpkgs also
## builds `contrib/statfs`, a debugging helper, which this recipe leaves out.
##
## ## Runtime
##
## Mounting needs the FUSE kernel interface and, for an unprivileged user,
## the setuid `fusermount3` (or `fusermount`) helper from fuse3. The catalog
## has no fuse3 identity yet, so it is not declared below; creating and
## inspecting an encrypted directory (`-init`, `-info`, `gocryptfs-xray`)
## needs neither. Nixpkgs patches the helper lookup to prefer NixOS's setuid
## wrapper directory and adds a `mount.fuse.gocryptfs` link for fstab mounts;
## both are distribution integration and are not applied here.
##
## License: MIT (the module code it links: BSD-3-Clause, Apache-2.0, MIT).
##
## Built in the cloud sandbox (V2): a path-mode build with Go 1.26.10 from
## the catalog's `go` release archive. `gocryptfs -version` printed
## `gocryptfs v2.7.0 without_openssl; go-fuse
## v2.12.1-0.20261018182834-2d50fff207d7; 2026-11-11 go1.26.10 linux/amd64`,
## the release archive's line except for the Go version; `-init` and `-info`
## ran on a scratch directory, and `gocryptfs-xray -dumpmasterkey` accepted
## the right password and refused a wrong one. Mounting was not tried.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  GocryptfsVersion* = "2.7.0"
  GocryptfsTag* = "v" & GocryptfsVersion
  GocryptfsSourceUrl* =
    "https://github.com/rfjakob/gocryptfs/releases/download/" & GocryptfsTag &
      "/gocryptfs_" & GocryptfsTag & "_src.tar.gz"
  GocryptfsSourceSha256* =
    "07814883fd67e5eda30c71f5570e265180cf9c4247a59cc2ac366f69aaebf3f5"
  GocryptfsSourceRepository* = "https://github.com/rfjakob/gocryptfs"
  ## The go-fuse module version `go.mod` requires (`go list -m`).
  GocryptfsGoFuseVersion* = "v2.12.1-0.20261018182834-2d50fff207d7"
  GocryptfsReleaseDate* = "2026-11-11"
  GocryptfsTags* = ["without_openssl"]
  GocryptfsLdflags* =
    "-X main.GitVersion=" & GocryptfsTag &
    " -X main.GitVersionFuse=" & GocryptfsGoFuseVersion &
    " -X main.BuildDate=" & GocryptfsReleaseDate
  GocryptfsExtraBinaries* = [("gocryptfs-xray", "./gocryptfs-xray")]

package gocryptfsSource:
  versions:
    "2.7.0":
      sourceRevision = GocryptfsTag
      sourceUrl = GocryptfsSourceUrl
      sourceRepository = GocryptfsSourceRepository

  fetch:
    url: GocryptfsSourceUrl
    sha256: GocryptfsSourceSha256
    # The asset wraps its tree in one `gocryptfs_v2.7.0_src/` directory, so
    # one component of strip lands `go.mod` at `src/`.
    extractStrip: 1

  nativeBuildDeps:
    # `go.mod` says `go 1.26.0`: a minimum, not a preference. cgo is off, so
    # the Go toolchain is the whole build.
    "go >=1.26"

  config:
    discard

  executable gocryptfs:
    discard
  executable `gocryptfs-xray`:
    discard

  build:
    setCurrentOwningPackageOverride("gocryptfsSource")
    try:
      let pkg = go_package(
        binaryName = "gocryptfs",
        tags = @GocryptfsTags,
        ldflags = GocryptfsLdflags,
        extraBinaries = @GocryptfsExtraBinaries)
      discard pkg.executable("gocryptfs")
      for (name, _) in GocryptfsExtraBinaries:
        discard pkg.executable(name)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
