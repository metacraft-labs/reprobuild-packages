## ast-grep -- structural code search, lint and rewrite (ast-grep/ast-grep).
## Patterns are written as code of the target language and matched against
## its Tree-sitter syntax tree, so `ast-grep run -p 'console.log($A)'` finds
## calls, not text.
##
## The command is `ast-grep`. Upstream also ships `sg`, a short alias it
## now deprecates: on Linux and macOS it is a small launcher that prints a
## deprecation warning and runs `ast-grep` from `PATH`.
##
## ## Realizations
##
## * Nix: `nixpkgs#ast-grep` at the catalog's canonical nixpkgs pin, which
##   installs `ast-grep` only (its `enableLegacySg` adds `sg`, off by
##   default).
## * Linux x86_64: upstream's release zip `app-x86_64-unknown-linux-gnu.zip`,
##   with `ast-grep` and `sg` at its root. Upstream publishes no checksum
##   file for it: its SHA-256 below was computed over the zip downloaded
##   from the GitHub release on 2026-12-10.
## * From source: `packages/source/ast-grep` builds the same version.
##
## Every archive arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  AstGrepVersion = "0.51.3"
  AstGrepLinuxZip = "https://github.com/ast-grep/ast-grep/releases/download/" &
    AstGrepVersion & "/app-x86_64-unknown-linux-gnu.zip"

package `ast-grep`:
  provisioning:
    nixPackage "nixpkgs#ast-grep", executablePath = "bin/ast-grep",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = AstGrepLinuxZip,
      sha256 = "22803eb0c5bf83164fb7fd76d4721d355ecf0c8466ef47342c1ec7d80897ca47",
      archiveType = "zip",
      executablePath = "ast-grep",
      packageId = "ast-grep@" & AstGrepVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:ast-grep@" & AstGrepVersion &
        ":linux-x86_64:sha256:22803eb0c5bf83164fb7fd76d4721d355ecf0c8466ef47342c1ec7d80897ca47",
      version = AstGrepVersion
