## vscode-langservers-extracted -- the HTML, CSS, JSON, Markdown and ESLint
## language servers of VS Code and vscode-eslint, packaged to run outside
## the editor (hrsh7th/vscode-langservers-extracted).
##
## Realizations:
##
## * Every platform: upstream's npm package, 4.10.0, with its runtime
##   dependency closure, run by `node`.
## * Linux and macOS, both architectures: the pinned nixpkgs'
##   `vscode-langservers-extracted`, which extracts the CSS, HTML, JSON and
##   ESLint servers from a VSCodium release (no Markdown server).
##
## ## The npm realization
##
## Upstream's repository holds no server sources: its release script clones
## microsoft/vscode and microsoft/vscode-eslint at whatever their default
## branches hold, compiles them with yarn and gulp, and Babel-transpiles each
## server's output into `lib/`. The published archive is that output. It is
## not a bundle: `lib/` loads 16 direct dependencies (the vscode language
## services, vscode-languageserver, typescript, core-js, ...) from
## `node_modules`. So the realization is the registry archive plus
## `closures/vscode-langservers-extracted.manifest`: the 34 archives
## `npm install --omit=dev` would put under `node_modules`, each pinned by
## URL and SHA-256. None declares an install script.
##
## The manifest is GENERATED from the `package-lock.json` upstream committed
## at the `v4.10.0` tag (commit 0a7a86dd), whose root entry is
## `vscode-langservers-extracted@4.10.0` with the same `dependencies` as the
## published `package.json`. Refresh it with the version:
##
##     git -C <checkout> show v<ver>:package-lock.json > /tmp/vle-lock.json
##     nim r tools/npm_closure_manifest.nim --lock=/tmp/vle-lock.json \
##       --expect=vscode-langservers-extracted@<ver> \
##       --lock-source='package-lock.json at vscode-langservers-extracted tag v<ver> (commit <sha>)' \
##       --out=packages/interfaces/vscode-langservers-extracted/closures/vscode-langservers-extracted.manifest
##
## The closure is platform-neutral JavaScript, so one arm with no `cpu`/`os`
## serves every host. A tarball record launches one command, and each npm
## `bin/vscode-*-language-server` is a two-line shim already named after
## its command (a launcher beside it would replace it), so this arm's
## launcher runs the JSON server's module directly as
## `vscode-json-language-server`. The other servers are in the same prefix:
## `node <prefix>/lib/{html,css,markdown,eslint}-language-server/...`, or the
## npm shims in `bin/`. The archive declares no `engines`; every server
## answered under node 24.
##
## The archive's SHA-256 was computed over the downloaded file, whose sha512
## matches the `integrity` the npm registry publishes for 4.10.0 (checked
## 2026-12-10). An LSP `initialize` sent to each of the five servers from
## the realized archive and closure answered with its capabilities.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  VscodeLangserversExtractedVersion = "4.10.0"
  VscodeLangserversExtractedSha256 =
    "d6e2d090d09c4b91daa74e9e7462a3d3f244efb96aa5111004cfffa49d6dc9ef"

package `vscode-langservers-extracted`:
  provisioning:
    nixPackage "nixpkgs#vscode-langservers-extracted",
      executablePath = "bin/vscode-json-language-server",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://registry.npmjs.org/vscode-langservers-extracted/-/" &
        "vscode-langservers-extracted-" & VscodeLangserversExtractedVersion &
        ".tgz",
      sha256 = VscodeLangserversExtractedSha256,
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "lib/json-language-server/node/jsonServerMain.js",
      executableAlias = "vscode-json-language-server",
      launcher = "node",
      closureManifest = "closures/vscode-langservers-extracted.manifest",
      packageId = "vscode-langservers-extracted@" &
        VscodeLangserversExtractedVersion,
      lockIdentity = "tarball:vscode-langservers-extracted@" &
        VscodeLangserversExtractedVersion & ":sha256:" &
        VscodeLangserversExtractedSha256
