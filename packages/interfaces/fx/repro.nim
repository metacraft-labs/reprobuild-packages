## fx -- the terminal JSON viewer and processor (antonmedv/fx).
##
## `fx data.json` opens an interactive, collapsible view of the document;
## `fx data.json .a.b` prints the result of an expression and exits, which is
## how scripts use it.
##
## Version 40.0.2, the latest upstream release. The from-source recipe
## `packages/source/fx` builds the same release. The Nix realization follows
## the catalog's shared nixpkgs pin, which carries the older 39.2.0, so it
## realizes that version until the pin moves.
##
## Upstream publishes bare executables with no archive around them, so every
## slice is `archiveType = "raw"` and realize renames the download to the
## declared `executablePath`. They are static, cgo-free builds. Upstream
## publishes no checksum file, so each SHA-256 below was computed over the
## bytes downloaded from the release (2026-12-10).

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  FxInterfaceVersion = "40.0.2"
  FxReleaseBase = "https://github.com/antonmedv/fx/releases/download/" &
    FxInterfaceVersion & "/fx_"

package fx:
  provisioning:
    nixPackage "nixpkgs#fx", executablePath = "bin/fx",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = FxReleaseBase & "linux_amd64",
      sha256 = "1bafc3685d531a2440cdf14d756d7aa396b1ed401eb51dda90148685e4eba9a8",
      archiveType = "raw",
      executablePath = "fx",
      version = FxInterfaceVersion,
      packageId = "fx@" & FxInterfaceVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:fx@" & FxInterfaceVersion &
        ":linux-x86_64:sha256:1bafc3685d531a2440cdf14d756d7aa396b1ed401eb51dda90148685e4eba9a8"

    tarball url = FxReleaseBase & "linux_arm64",
      sha256 = "fea049506ea3cbe64384d45e53df2ca11b433af05c1b72aa1f846fa4bed4ed0c",
      archiveType = "raw",
      executablePath = "fx",
      version = FxInterfaceVersion,
      packageId = "fx@" & FxInterfaceVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:fx@" & FxInterfaceVersion &
        ":linux-aarch64:sha256:fea049506ea3cbe64384d45e53df2ca11b433af05c1b72aa1f846fa4bed4ed0c"

    tarball url = FxReleaseBase & "darwin_amd64",
      sha256 = "41ea20ec4addf232a5c9dcd786af76b10c54ec3d9cf71086af58b02038af87ce",
      archiveType = "raw",
      executablePath = "fx",
      version = FxInterfaceVersion,
      packageId = "fx@" & FxInterfaceVersion,
      cpu = "x86_64",
      os = "macos",
      lockIdentity = "tarball:fx@" & FxInterfaceVersion &
        ":macos-x86_64:sha256:41ea20ec4addf232a5c9dcd786af76b10c54ec3d9cf71086af58b02038af87ce"

    tarball url = FxReleaseBase & "darwin_arm64",
      sha256 = "dc72348c27b6716388076857580f28d0d09bfc1b01d6d9986694e771ecdcc1ca",
      archiveType = "raw",
      executablePath = "fx",
      version = FxInterfaceVersion,
      packageId = "fx@" & FxInterfaceVersion,
      cpu = "aarch64",
      os = "macos",
      lockIdentity = "tarball:fx@" & FxInterfaceVersion &
        ":macos-aarch64:sha256:dc72348c27b6716388076857580f28d0d09bfc1b01d6d9986694e771ecdcc1ca"

    tarball url = FxReleaseBase & "windows_amd64.exe",
      sha256 = "9bd2715d51cbbb478720f060a04fc0501ca5a66e24782652ff423aa86735fe06",
      archiveType = "raw",
      executablePath = "fx.exe",
      version = FxInterfaceVersion,
      packageId = "fx@" & FxInterfaceVersion,
      cpu = "x86_64",
      os = "windows",
      lockIdentity = "tarball:fx@" & FxInterfaceVersion &
        ":windows-x86_64:sha256:9bd2715d51cbbb478720f060a04fc0501ca5a66e24782652ff423aa86735fe06"

    tarball url = FxReleaseBase & "windows_arm64.exe",
      sha256 = "43f0b5d98fe78843734d483c0f604953a22616e021530540a4ca2925be933c40",
      archiveType = "raw",
      executablePath = "fx.exe",
      version = FxInterfaceVersion,
      packageId = "fx@" & FxInterfaceVersion,
      cpu = "aarch64",
      os = "windows",
      lockIdentity = "tarball:fx@" & FxInterfaceVersion &
        ":windows-aarch64:sha256:43f0b5d98fe78843734d483c0f604953a22616e021530540a4ca2925be933c40"
