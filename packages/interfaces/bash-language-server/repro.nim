## bash-language-server -- a language server for Bash and POSIX shell
## (bash-lsp/bash-language-server).
##
## Realizations:
##
## * Every platform: upstream's npm package, 5.8.1, with its runtime
##   dependency closure, run by `node`.
## * Linux and macOS, both architectures: the pinned nixpkgs'
##   `bash-language-server`.
##
## ## The npm realization
##
## The published archive is the TypeScript compiler's output (`out/`), not
## a bundle: `out/cli.js` loads eight direct dependencies from
## `node_modules`, and the parser reads `tree-sitter-bash.wasm` beside
## `out/` and `web-tree-sitter.wasm` from its own package by path. So the
## realization is the registry archive plus
## `closures/bash-language-server.manifest`: the 35 archives
## `npm install --omit=dev` would put under `node_modules`, each pinned by
## URL and SHA-256. None declares an install script.
##
## Upstream commits only a pnpm lock (pnpm-lock.yaml at tag `server-5.8.1`),
## which `tools/npm_closure_manifest.nim` cannot read, so the lock the
## manifest is generated from was resolved by npm as of the release's
## publish time and is named in the manifest's header. Refresh it with the
## version:
##
##     mkdir /tmp/bls && cd /tmp/bls && echo '{"private":true}' > package.json
##     npm install bash-language-server@<ver> --package-lock-only \
##       --ignore-scripts --before=<the version's publish time>
##     nim r tools/npm_closure_manifest.nim --lock=/tmp/bls/package-lock.json \
##       --root=node_modules/bash-language-server \
##       --expect=bash-language-server@<ver> --lock-source='<the command>' \
##       --out=packages/interfaces/bash-language-server/closures/bash-language-server.manifest
##
## The closure is platform-neutral JavaScript and WebAssembly, so one arm
## with no `cpu`/`os` serves every host. `launcher = "node"` writes
## `bash-language-server` and `bash-language-server.cmd` beside `out/cli.js`;
## the server is started as `bash-language-server start`. It needs
## node >= 20. Nixpkgs puts `shellcheck` on the server's PATH for its
## linting; here a profile that wants those diagnostics adds `shellcheck`
## (and `shfmt` for formatting) itself.
##
## The archive's SHA-256 was computed over the downloaded file, whose sha512
## matches the `integrity` the npm registry publishes for 5.8.1 (published
## 2026-09-19; checked 2026-12-10). An LSP `initialize` sent to
## `node out/cli.js start` from the realized archive and closure answered
## with its capabilities.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  BashLanguageServerVersion = "5.8.1"
  BashLanguageServerSha256 =
    "2ae910de8c50f4ec148222bdc580c121f2c621bdacc1225716218ca700f8ec79"

package `bash-language-server`:
  provisioning:
    nixPackage "nixpkgs#bash-language-server",
      executablePath = "bin/bash-language-server",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://registry.npmjs.org/bash-language-server/-/" &
        "bash-language-server-" & BashLanguageServerVersion & ".tgz",
      sha256 = BashLanguageServerSha256,
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "out/cli.js",
      executableAlias = "bash-language-server",
      launcher = "node",
      closureManifest = "closures/bash-language-server.manifest",
      packageId = "bash-language-server@" & BashLanguageServerVersion,
      lockIdentity = "tarball:bash-language-server@" &
        BashLanguageServerVersion & ":sha256:" & BashLanguageServerSha256
