## rustscan — a fast port scanner that hands the open ports it finds to
## nmap (RustScan/RustScan).
##
## `packages/source/rustscan` builds release 2.4.1 from source.
##
## * Nix: nixpkgs's `rustscan` attribute, 2.4.1 at the catalog's pinned
##   revision, which also points the program at nixpkgs's nmap.
##
## No release-archive arm is declared. Upstream's Linux x86_64 asset for
## 2.4.1, `x86_64-linux-rustscan.tar.gz.zip`, is a zip that holds a tar.gz
## that holds the executable, and the provisioning unpacks one archive
## layer. Upstream publishes no checksum files.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package rustscan:
  provisioning:
    nixPackage "nixpkgs#rustscan", executablePath = "bin/rustscan",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
