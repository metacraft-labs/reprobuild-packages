## editorconfig-checker — checks files against their `.editorconfig` rules
## (editorconfig-checker/editorconfig-checker).
##
## The release archives are upstream's own for 4.0.2:
##
## * Linux x86_64 and aarch64: `editorconfig-checker-linux-<arch>.tar.gz`,
##   static (`CGO_ENABLED=0`) builds with the `editorconfig-checker`
##   executable at the archive's root beside the licence, README and
##   changelog, so nothing is stripped.
##
## Only Linux arms are declared; upstream also publishes macOS and Windows
## builds, which a later change can add.
##
## Each SHA-256 below is the one upstream publishes for the asset in the
## release's `checksums.txt`, and matches the archive downloaded and hashed
## here (2026-12-10).
##
## The Nix realization follows the catalog's shared nixpkgs pin, which
## carries 3.6.0: the same command, but one major release behind the
## archives. A project that needs 4.x behaviour selects an archive or the
## from-source realization `packages/source/editorconfig-checker`.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  EditorconfigCheckerVersion = "4.0.2"
  EditorconfigCheckerBase =
    "https://github.com/editorconfig-checker/editorconfig-checker/" &
    "releases/download/v" & EditorconfigCheckerVersion &
    "/editorconfig-checker-"

package "editorconfig-checker":
  provisioning:
    nixPackage "nixpkgs#editorconfig-checker",
      executablePath = "bin/editorconfig-checker",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = EditorconfigCheckerBase & "linux-amd64.tar.gz",
      sha256 = "44efaef3ed14c6ab52eb87481d78e5e5c204796dccf26e2f4598a61ba17f8003",
      archiveType = "tar.gz",
      executablePath = "editorconfig-checker",
      packageId = "editorconfig-checker@" & EditorconfigCheckerVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:editorconfig-checker@" &
        EditorconfigCheckerVersion &
        ":linux-x86_64:sha256:44efaef3ed14c6ab52eb87481d78e5e5c204796dccf26e2f4598a61ba17f8003"

    tarball url = EditorconfigCheckerBase & "linux-arm64.tar.gz",
      sha256 = "abad76da8c9950fdc2a314bcd66969172aa823e9c595fa7e3a389a91e34d025e",
      archiveType = "tar.gz",
      executablePath = "editorconfig-checker",
      packageId = "editorconfig-checker@" & EditorconfigCheckerVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:editorconfig-checker@" &
        EditorconfigCheckerVersion &
        ":linux-aarch64:sha256:abad76da8c9950fdc2a314bcd66969172aa823e9c595fa7e3a389a91e34d025e"
