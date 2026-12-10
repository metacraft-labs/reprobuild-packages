## pgformatter — the PostgreSQL SQL and PL/pgSQL formatter (darold/pgFormatter).
##
## The command is `pg_format`, a Perl program that needs only Perl's core
## modules.
##
## Realization: nixpkgs' `pgformatter`, at the pinned nixpkgs, which carries
## 5.6. No release archive is pinned: upstream publishes source tags only.
## `packages/source/pgformatter` builds 5.11, the latest release, from its
## tag; the two differ by release only, not by the command they provide.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package pgformatter:
  provisioning:
    nixPackage "nixpkgs#pgformatter", executablePath = "bin/pg_format",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
