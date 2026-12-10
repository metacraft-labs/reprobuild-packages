## dprint — the pluggable code-formatting platform (dprint/dprint).
##
## dprint itself formats nothing: every language is a Wasm plugin the user
## names in `dprint.json` and dprint downloads on first use, pinned by the
## checksum written after the plugin's URL. None is bundled here.
##
## The release archives are upstream's own for 0.66.3:
##
## * Linux x86_64 and aarch64: the static `-unknown-linux-musl` builds,
##   chosen over the `-unknown-linux-gnu` ones so the program runs without a
##   matching glibc. Each zip holds the `dprint` executable at its root.
##
## Only Linux arms are declared; upstream also publishes macOS and Windows
## builds, which a later change can add.
##
## Each SHA-256 below is the one upstream publishes for the asset in the
## release's `SHASUMS256.txt`, and matches the archive downloaded and hashed
## here (2026-12-10).
##
## The Nix realization follows the catalog's shared nixpkgs pin, which
## carries 0.50.2; it differs from the archives by release only, not by the
## command it provides.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  DprintVersion = "0.66.3"
  DprintBase = "https://github.com/dprint/dprint/releases/download/" &
    DprintVersion & "/dprint-"

package dprint:
  provisioning:
    nixPackage "nixpkgs#dprint", executablePath = "bin/dprint",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = DprintBase & "x86_64-unknown-linux-musl.zip",
      sha256 = "ad0e7135fb82201352437aac13064396cd90e68421c43c2bde57b9d6bb5a9bd8",
      archiveType = "zip",
      executablePath = "dprint",
      packageId = "dprint@" & DprintVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:dprint@" & DprintVersion &
        ":linux-x86_64:sha256:ad0e7135fb82201352437aac13064396cd90e68421c43c2bde57b9d6bb5a9bd8"

    tarball url = DprintBase & "aarch64-unknown-linux-musl.zip",
      sha256 = "f6e0c7072a760911851232dc7e1d7b33eed4dd507a4f90892f21eaea05cbeb98",
      archiveType = "zip",
      executablePath = "dprint",
      packageId = "dprint@" & DprintVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:dprint@" & DprintVersion &
        ":linux-aarch64:sha256:f6e0c7072a760911851232dc7e1d7b33eed4dd507a4f90892f21eaea05cbeb98"
