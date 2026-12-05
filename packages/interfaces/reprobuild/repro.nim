## reprobuild -- Reprobuild, the reproducible build and environment tool (`repro`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It has no Nix
## contribution: a Nix consumer gets it from the reprobuild flake, not from a
## nixpkgs attribute; its Nix realization is the consumer's mapping
## (GNM-AREQ3).
##
## ## Realizations
##
## Reprobuild's own release archives for 0.2.36, the newest published
## release when this was written (https://github.com/metacraft-labs/reprobuild/releases/tag/v0.2.36):
##
## * Linux x86_64 and aarch64, macOS aarch64:
##   `reprobuild-0.2.36-<os>-<cpu>.tar.gz`, everything under
##   `reprobuild-0.2.36-<os>-<cpu>/`, which `stripComponents = 1` removes.
## * Windows x86_64: `reprobuild-0.2.36-windows-x86_64.zip`, the same layout
##   with `.exe` executables. Upstream publishes no Windows aarch64 or macOS
##   x86_64 archive for this release.
##
## The realized prefix runs `bin/reprobuild`, the engine; a profile that names
## this package gets the launcher `reprobuild`. `bin/repro` (the client) is
## in the prefix too, but a package exports only its own name, so the `repro`
## a shell finds stays the one the host already provides.
##
## ## Shell completion
##
## Each archive carries the completion scripts of `repro` in clispec's
## archive layout, `share/repro/completions/{repro.bash,_repro,repro.fish,repro.ps1}`
## (the zip carries only `repro.ps1`). `repro home apply` finds them there and
## links them into the profile generation's completion tree, so a profile that
## names this package completes `repro` in every shell it writes a block for.
## The scripts are generic: they ask whichever `repro` comes first on `PATH`.
##
## Each SHA-256 below was computed over the downloaded archive and matches the
## release's own `SHA256SUMS` (2026-12-04). The pinned release moves only when
## a newer one is published.

import repro_project_dsl

const
  ReprobuildVersion = "0.2.36"
  ReprobuildBase = "https://github.com/metacraft-labs/reprobuild/releases/download/v" &
    ReprobuildVersion & "/reprobuild-" & ReprobuildVersion

package reprobuild:
  provisioning:
    tarball url = ReprobuildBase & "-linux-x86_64.tar.gz",
      sha256 = "992ee4db87e8a76920d5df86170a27a264af2370add7801b152df21644c72d98",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "bin/reprobuild",
      packageId = "reprobuild@" & ReprobuildVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:reprobuild@" & ReprobuildVersion &
        ":linux-x86_64:sha256:992ee4db87e8a76920d5df86170a27a264af2370add7801b152df21644c72d98"

    tarball url = ReprobuildBase & "-linux-aarch64.tar.gz",
      sha256 = "199126c6e9c5ca978397cb489b5f75bff450c2aeff9829155d35b7408a22e7d1",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "bin/reprobuild",
      packageId = "reprobuild@" & ReprobuildVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:reprobuild@" & ReprobuildVersion &
        ":linux-aarch64:sha256:199126c6e9c5ca978397cb489b5f75bff450c2aeff9829155d35b7408a22e7d1"

    tarball url = ReprobuildBase & "-darwin-aarch64.tar.gz",
      sha256 = "45cae3ce689faa4bbcf1624b60f124ebed55ec1a87aa4e0d4655a9b6d2e26d84",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "bin/reprobuild",
      packageId = "reprobuild@" & ReprobuildVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:reprobuild@" & ReprobuildVersion &
        ":macos-aarch64:sha256:45cae3ce689faa4bbcf1624b60f124ebed55ec1a87aa4e0d4655a9b6d2e26d84"

    tarball url = ReprobuildBase & "-windows-x86_64.zip",
      sha256 = "57319f4475de3fbb5b17154e538f89a460c085bdd641c1d55fbde2a83be64eb7",
      archiveType = "zip",
      stripComponents = 1,
      executablePath = "bin/reprobuild.exe",
      packageId = "reprobuild@" & ReprobuildVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:reprobuild@" & ReprobuildVersion &
        ":windows-x86_64:sha256:57319f4475de3fbb5b17154e538f89a460c085bdd641c1d55fbde2a83be64eb7"
