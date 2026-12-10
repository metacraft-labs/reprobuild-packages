## yamlfmt — the extensible YAML formatter (google/yamlfmt).
##
## The release archives are upstream's own for 0.21.0:
##
## * Linux x86_64 and aarch64: `yamlfmt_0.21.0_Linux_<arch>.tar.gz`, static
##   (`CGO_ENABLED=0`) builds with the `yamlfmt` executable at the archive's
##   root beside the licence and README, so nothing is stripped.
##
## Only Linux arms are declared; upstream also publishes macOS and Windows
## builds, which a later change can add.
##
## Each SHA-256 below is the one upstream publishes for the asset in the
## release's `checksums.txt`, and matches the archive downloaded and hashed
## here (2026-12-10).
##
## The Nix realization follows the catalog's shared nixpkgs pin, which
## carries 0.20.0; it differs from the archives by release only, not by the
## command it provides.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  YamlfmtVersion = "0.21.0"
  YamlfmtBase = "https://github.com/google/yamlfmt/releases/download/v" &
    YamlfmtVersion & "/yamlfmt_" & YamlfmtVersion & "_"

package yamlfmt:
  provisioning:
    nixPackage "nixpkgs#yamlfmt", executablePath = "bin/yamlfmt",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = YamlfmtBase & "Linux_x86_64.tar.gz",
      sha256 = "1f300d9257b232bb3b541d7fb1b0e6b3c121bcbab381c86cd38cb8722be8a566",
      archiveType = "tar.gz",
      executablePath = "yamlfmt",
      packageId = "yamlfmt@" & YamlfmtVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:yamlfmt@" & YamlfmtVersion &
        ":linux-x86_64:sha256:1f300d9257b232bb3b541d7fb1b0e6b3c121bcbab381c86cd38cb8722be8a566"

    tarball url = YamlfmtBase & "Linux_arm64.tar.gz",
      sha256 = "5b2689c963b177271330c5ce8ca7396751107e5a826be46f03d2cb9b6f0c7784",
      archiveType = "tar.gz",
      executablePath = "yamlfmt",
      packageId = "yamlfmt@" & YamlfmtVersion,
      cpu = "aarch64",
      os = "linux",
      lockIdentity = "tarball:yamlfmt@" & YamlfmtVersion &
        ":linux-aarch64:sha256:5b2689c963b177271330c5ce8ca7396751107e5a826be46f03d2cb9b6f0c7784"
