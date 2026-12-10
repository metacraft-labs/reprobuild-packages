## monolith — save a web page, with its CSS, images and scripts embedded,
## as a single HTML file (Y2Z/monolith).
##
## `packages/source/monolith` builds the same release from source.
##
## Version 2.12.0:
##
## * Nix: nixpkgs's `monolith` attribute, which the catalog's pinned
##   revision carries at 2.10.1.
## * Linux x86_64: `monolith-cli-linux-x86_64`, the command-line program as a
##   bare executable (no archive), so the arm is `archiveType = "raw"` and
##   the realize step names the download `monolith`. It is dynamically
##   linked against glibc 2.34 or newer and needs nothing else from the
##   host (libc, libm and libgcc_s); its TLS is compiled in (rustls).
##   Upstream's `Monolith-*` AppImages and app bundles are the separate GUI
##   program and are not pinned.
##
## Upstream publishes no checksum file of its own. The SHA-256 below was
## computed over the executable downloaded from the release on 2026-12-10;
## a second, independent download hashed the same. Only the Linux x86_64
## executable is pinned here.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  MonolithVersion = "2.12.0"
  MonolithBase = "https://github.com/Y2Z/monolith/releases/download/v" &
    MonolithVersion & "/monolith-cli-"

package monolith:
  provisioning:
    nixPackage "nixpkgs#monolith", executablePath = "bin/monolith",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = MonolithBase & "linux-x86_64",
      sha256 = "5d6db497e19b51db0c95362b41c966d2e4b18ecd415795f7ac2d324fd5adbcf6",
      archiveType = "raw",
      executablePath = "monolith",
      packageId = "monolith@" & MonolithVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:monolith@" & MonolithVersion &
        ":linux-x86_64:sha256:5d6db497e19b51db0c95362b41c966d2e4b18ecd415795f7ac2d324fd5adbcf6",
      version = MonolithVersion
