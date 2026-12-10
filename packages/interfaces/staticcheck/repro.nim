## staticcheck -- the Go static analyzer from Staticcheck (dominikh/go-tools,
## Go module `honnef.co/go/tools`).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its command is
## `staticcheck`. Analysing a package runs `go list`, so a Go toolchain has to
## be on `PATH` when it is used; `staticcheck -version` needs none.
##
## Two realizations:
##
## * Nix: nixpkgs packages Staticcheck as the attribute `go-tools` (there is
##   no `staticcheck` attribute or alias), which installs `bin/staticcheck`
##   beside the `structlayout` commands. The pinned nixpkgs carries 2025.1.1.
## * Linux x86_64: upstream's release archive for 2026.2.2 (module version
##   v0.8.2), `staticcheck_linux_amd64.tar.gz`, which wraps the static,
##   cgo-free executable in a `staticcheck/` directory, so one component is
##   stripped. Its SHA-256 is the one upstream publishes beside the archive
##   (`staticcheck_linux_amd64.tar.gz.sha256`) and matches the bytes
##   downloaded on 2026-12-10, whose executable printed
##   `staticcheck 2026.2.2 (0.8.2)`.
##
## The from-source recipe `packages/source/staticcheck` builds the same
## 2026.2.2 release.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  StaticcheckVersion* = "2026.2.2"
  StaticcheckLinuxAmd64Sha256* =
    "14c081e0f0d05b5a4d4c53fd3d357d4a5af9d20501465fefc9024ee828d3aa5c"

package staticcheck:
  provisioning:
    nixPackage "nixpkgs#go-tools", executablePath = "bin/staticcheck",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://github.com/dominikh/go-tools/releases/download/" &
        StaticcheckVersion & "/staticcheck_linux_amd64.tar.gz",
      sha256 = StaticcheckLinuxAmd64Sha256,
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "staticcheck",
      version = StaticcheckVersion,
      packageId = "staticcheck@" & StaticcheckVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:staticcheck@" & StaticcheckVersion &
        ":linux-x86_64:sha256:" & StaticcheckLinuxAmd64Sha256
