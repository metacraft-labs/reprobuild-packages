## yaml-language-server -- Red Hat's language server for YAML, with JSON
## Schema validation (redhat-developer/yaml-language-server).
##
## Realizations:
##
## * Every platform: upstream's npm package, 2.0.0, with its runtime
##   dependency closure, run by `node`.
## * Linux and macOS, both architectures: the pinned nixpkgs'
##   `yaml-language-server`.
##
## ## The npm realization
##
## The published archive is the TypeScript compiler's output (`out/src/`),
## not a bundle: it imports 13 direct dependencies from `node_modules` and
## reads its `l10n/` bundle by path. So the realization is the registry
## archive plus `closures/yaml-language-server.manifest`: the 19 archives
## `npm install --omit=dev` would put under `node_modules`, each pinned by
## URL and SHA-256. None declares an install script.
##
## The manifest is GENERATED from the `package-lock.json` upstream committed
## at the `2.0.0` tag (commit 6301340c), whose root entry is
## `yaml-language-server@2.0.0` with the same `dependencies` as the
## published `package.json`. Refresh it with the version:
##
##     git -C <yaml-language-server checkout> show <tag>:package-lock.json \
##       > /tmp/yls-lock.json
##     nim r tools/npm_closure_manifest.nim --lock=/tmp/yls-lock.json \
##       --expect=yaml-language-server@<ver> \
##       --lock-source='package-lock.json at yaml-language-server tag <tag> (commit <sha>)' \
##       --out=packages/interfaces/yaml-language-server/closures/yaml-language-server.manifest
##
## The closure is platform-neutral JavaScript, so one arm with no `cpu`/`os`
## serves every host. The npm `bin` (`bin/yaml-language-server`) is itself
## named `yaml-language-server`, so a launcher beside it would replace it;
## the launcher therefore runs `out/src/server.js`, the module that `bin`
## imports after handling `--version`. Started as
## `yaml-language-server --stdio`, it serves the same protocol; it reports
## its `serverInfo.version` as `unknown`, because the `bin` is what sets it.
## It needs node >= 22.13.
##
## The archive's SHA-256 was computed over the downloaded file, whose sha512
## matches the `integrity` the npm registry publishes for 2.0.0 (checked
## 2026-12-10). An LSP `initialize` sent to `node out/src/server.js --stdio`
## from the realized archive and closure answered with its capabilities.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  YamlLanguageServerVersion = "2.0.0"
  YamlLanguageServerSha256 =
    "8dcd68cc8bcdde719def62e651de9744576d3227de2e4ab85961603c92a52423"

package `yaml-language-server`:
  provisioning:
    nixPackage "nixpkgs#yaml-language-server",
      executablePath = "bin/yaml-language-server",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = "https://registry.npmjs.org/yaml-language-server/-/" &
        "yaml-language-server-" & YamlLanguageServerVersion & ".tgz",
      sha256 = YamlLanguageServerSha256,
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "out/src/server.js",
      executableAlias = "yaml-language-server",
      launcher = "node",
      closureManifest = "closures/yaml-language-server.manifest",
      packageId = "yaml-language-server@" & YamlLanguageServerVersion,
      lockIdentity = "tarball:yaml-language-server@" &
        YamlLanguageServerVersion & ":sha256:" & YamlLanguageServerSha256
