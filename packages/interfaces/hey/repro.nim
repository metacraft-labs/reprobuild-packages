## hey -- an HTTP load generator: it sends a number of requests to one URL
## with a given concurrency (or for a given duration, or at a given rate per
## worker) and prints a summary of the response times, a latency histogram
## and distribution, and the status codes received (rakyll/hey, formerly
## rakyll/boom; an ApacheBench replacement).
##
## Version 0.1.5 is the latest upstream release. The from-source recipe
## `packages/source/hey` builds it. The pinned nixpkgs carries 0.1.4, one
## release behind, so its realization below reports the older version.
##
## No release archive is pinned. Upstream publishes no versioned binaries.
## The only downloads it links are unversioned objects in a storage bucket
## (`hey-releases/hey_<os>_amd64`). They are overwritten in place and were
## not built from the release tag, so no digest of them can name 0.1.5.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package hey:
  provisioning:
    nixPackage "nixpkgs#hey", executablePath = "bin/hey",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
