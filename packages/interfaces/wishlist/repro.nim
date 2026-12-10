## wishlist -- Charm's SSH directory (charmbracelet/wishlist): a menu of SSH
## endpoints, read from `~/.ssh/config` or a YAML file, that connects to the
## chosen one; run locally or served as an SSH app with `wishlist serve`.
##
## ## Realizations
##
## * Nix: `nixpkgs#wishlist` at the catalog's shared nixpkgs pin, which
##   carries this same 0.15.2.
## * Upstream's release archives for 0.15.2
##   (https://github.com/charmbracelet/wishlist/releases/tag/v0.15.2):
##   `wishlist_0.15.2_<OS>_<arch>.tar.gz` for Linux and Darwin on x86_64 and
##   arm64, and `wishlist_0.15.2_Windows_x86_64.zip`. Each holds the
##   executable beside `LICENSE`, `README.md`, `completions/` and `manpages/`
##   under `wishlist_0.15.2_<OS>_<arch>/`, which `stripComponents = 1`
##   removes. Upstream publishes no Windows arm64 build.
## * From source: `packages/source/wishlist` builds the same release.
##
## Every arm declares its `version`, so a ranged `uses:` can select it.
##
## Every SHA-256 below is the one upstream's `checksums.txt` for the release
## lists. Each archive was downloaded and its digest recomputed to match
## (2026-12-10), and its listing holds the executable at `executablePath`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  WishlistVersion = "0.15.2"
  WishlistBase =
    "https://github.com/charmbracelet/wishlist/releases/download/v" &
    WishlistVersion & "/wishlist_" & WishlistVersion & "_"

package wishlist:
  provisioning:
    nixPackage "nixpkgs#wishlist", executablePath = "bin/wishlist",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = WishlistBase & "Linux_x86_64.tar.gz",
      sha256 = "09b9bf4623b77b115e85403440122128a15edfc3021d3fac9f2c0ab01fb32555",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "wishlist",
      packageId = "wishlist@" & WishlistVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:wishlist@" & WishlistVersion &
        ":linux-x86_64:sha256:09b9bf4623b77b115e85403440122128a15edfc3021d3fac9f2c0ab01fb32555",
      version = WishlistVersion

    tarball url = WishlistBase & "Linux_arm64.tar.gz",
      sha256 = "8098b23e4e2464cf9507c58da572a9de396114c7bc9cda4eda7e3316d57754b9",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "wishlist",
      packageId = "wishlist@" & WishlistVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:wishlist@" & WishlistVersion &
        ":linux-aarch64:sha256:8098b23e4e2464cf9507c58da572a9de396114c7bc9cda4eda7e3316d57754b9",
      version = WishlistVersion

    tarball url = WishlistBase & "Darwin_x86_64.tar.gz",
      sha256 = "692f97e88c800f54696453b5ba3fcb6817ebad0f655f057d3794a8adbdc7c60e",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "wishlist",
      packageId = "wishlist@" & WishlistVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:wishlist@" & WishlistVersion &
        ":macos-x86_64:sha256:692f97e88c800f54696453b5ba3fcb6817ebad0f655f057d3794a8adbdc7c60e",
      version = WishlistVersion

    tarball url = WishlistBase & "Darwin_arm64.tar.gz",
      sha256 = "733c360a25b3787e5b33576a406124867d8de42ee7be604e67ca2cdb9ba779c4",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "wishlist",
      packageId = "wishlist@" & WishlistVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:wishlist@" & WishlistVersion &
        ":macos-aarch64:sha256:733c360a25b3787e5b33576a406124867d8de42ee7be604e67ca2cdb9ba779c4",
      version = WishlistVersion

    tarball url = WishlistBase & "Windows_x86_64.zip",
      sha256 = "b0122f03751ba00bbc9678814d31319f823e9b0a3f4e0790f36f7c7e6e11e945",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "wishlist.exe",
      packageId = "wishlist@" & WishlistVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:wishlist@" & WishlistVersion &
        ":windows-x86_64:sha256:b0122f03751ba00bbc9678814d31319f823e9b0a3f4e0790f36f7c7e6e11e945",
      version = WishlistVersion
