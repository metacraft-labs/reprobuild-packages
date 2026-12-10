## typescript-language-server -- the Language Server Protocol front end for
## TypeScript's `tsserver` (typescript-language-server/
## typescript-language-server).
##
## Realizations:
##
## * Every platform: upstream's npm package, 6.1.0, run by `node`.
## * Linux and macOS, both architectures: the pinned nixpkgs'
##   `typescript-language-server`, whose fallback `tsserver` is nixpkgs'
##   TypeScript 5.
##
## From source: `packages/source/typescript-language-server`, whose build
## reproduces the npm archive's `lib/cli.mjs` byte for byte.
##
## ## The npm realization
##
## The published archive holds the rollup bundle `lib/cli.mjs`, which has no
## run-time dependencies, so it needs no closure manifest. `launcher =
## "node"` writes `typescript-language-server` and its `.cmd` beside the
## bundle. It needs node >= 22.22.2.
##
## The server drives `tsserver.js`, which TypeScript ships up to 6.x (not
## the native TypeScript 7): it uses the workspace's
## `node_modules/typescript`, or the path an editor passes as
## `initializationOptions.tsserver.path`.
##
## The archive's SHA-256 was computed over the downloaded file, whose sha512
## matches the `integrity` the npm registry publishes for 6.1.0 (published
## 2026-11-12; checked 2026-12-10). An LSP `initialize` sent to
## `node lib/cli.mjs --stdio`, with a TypeScript 6.0.3 `tsserver.js` as
## `tsserver.path`, answered with its capabilities.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  TypescriptLanguageServerVersion = "6.1.0"
  TypescriptLanguageServerSha256 =
    "7e32f3958f4ce9f6e5d7169dd091602456896d2768a62a32b5abc62ea51767b0"

package `typescript-language-server`:
  provisioning:
    nixPackage "nixpkgs#typescript-language-server",
      executablePath = "bin/typescript-language-server",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://registry.npmjs.org/typescript-language-server/-/" &
        "typescript-language-server-" & TypescriptLanguageServerVersion &
        ".tgz",
      sha256 = TypescriptLanguageServerSha256,
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "lib/cli.mjs",
      executableAlias = "typescript-language-server",
      launcher = "node",
      packageId = "typescript-language-server@" &
        TypescriptLanguageServerVersion,
      lockIdentity = "tarball:typescript-language-server@" &
        TypescriptLanguageServerVersion & ":sha256:" &
        TypescriptLanguageServerSha256
