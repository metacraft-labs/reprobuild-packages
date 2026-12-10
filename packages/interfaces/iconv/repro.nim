## iconv -- the C library's character-set conversion program.
##
## A build that needs to know which encodings the C library's iconv(3)
## converts runs this program: recode's build lists them with `iconv -l`
## into the table its iconv module registers (`packages/source/recode`).
##
## Realization: the pinned nixpkgs' `iconv` attribute. On glibc and musl
## hosts it is the C library's own `bin` output (on Linux, glibc's `iconv`,
## from the output the standard library's `ldd` comes from); on macOS it is
## the `bin` output of nixpkgs' Darwin libiconv. GNU libiconv's program is
## another package: `packages/source/libiconv` builds it, and it lists GNU
## libiconv's encodings, not the C library's.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

package iconv:
  provisioning:
    nixPackage "nixpkgs#iconv", executablePath = "bin/iconv",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash
