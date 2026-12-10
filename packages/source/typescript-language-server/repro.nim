## `typescript-language-server` from source.
##
## The Language Server Protocol front end for TypeScript's `tsserver`
## (typescript-language-server/typescript-language-server, Apache-2.0 and
## MIT). It is a single rollup bundle, `lib/cli.mjs`, with no run-time
## dependencies, so it fits the `from-source-npm` convention as gemini-cli
## does: fetch the tagged source, materialise the committed build closure
## into a private npm cache, `npm ci --offline`, run upstream's own `build`
## script, and install a node launcher for the bundle.
##
## ## What the version pins
##
## 6.1.0, the npm `latest` (published 2026-11-12), at tag `v6.1.0`
## (commit bd67fe30). GitHub's tag archive, not the npm archive: the npm
## archive is the bundle this recipe builds.
##
## The archive's SHA-256 was NOT taken from a download: GitHub's archive
## endpoints refused this environment. It was computed over
## `git archive --format=tar --prefix=typescript-language-server-6.1.0/
## v6.1.0 | gzip -cn` of the tag fetched with plain git, the procedure that
## reproduces GitHub's own tag archives (checked against the downloaded
## digests the gemini-cli and addlicense recipes pin). The fetch verifies
## it, so a mismatch fails the first build that downloads the archive.
##
## ## The dependency closure, and why the lock is npm's
##
## Upstream builds with pnpm and commits only `pnpm-lock.yaml`, which
## `npm ci` cannot read. `npm-build-closure.package-lock.json` beside this
## file is therefore npm's own resolution of the tag's `package.json`,
## taken as of the release's publish time:
##
##     npm install --package-lock-only --ignore-scripts --legacy-peer-deps \
##       --before=2026-11-12T21:01:10.810Z      # npm 10.9.9, in the v6.1.0 tree
##
## Its versions differ from pnpm's in places (rollup 4.70.2 against 4.68.2,
## for example), yet the bundle it builds is byte-identical to the
## `lib/cli.mjs` upstream published to npm for 6.1.0 (sha256 4fa97333...,
## checked 2026-12-10). `npm-build-closure.manifest` pins every archive of
## that lock (220, dev and every platform's optional entries) by URL and
## SHA-256, each checked against the lock's sha512 `integrity` first.
##
## `--legacy-peer-deps` is needed twice: the devDependencies pin
## `@vitest/coverage-v8` 5.1.0 against a `vitest` that resolves to 5.1.2, a
## peer conflict on which npm's resolver crashes ("Cannot read properties of
## null (reading 'edgesOut')") rather than reporting it. pnpm accepts it. The
## same setting is passed to the build (`extraEnv`), or `npm ci` crashes the
## same way on the committed lock.
##
## `ignoreScripts`: upstream's `prepare` installs git hooks (husky), and the
## only install script in the closure is `fsevents`'s, which is macOS-only
## and unused by the bundle.
##
## ## tsserver at run time
##
## The server drives `tsserver.js`, which TypeScript ships up to 6.x. The
## catalog's `typescript` recipe builds TypeScript 7, the native port, which
## has no `tsserver` (it serves LSP itself: `tsc --lsp --stdio`), so this
## recipe does not declare it as a run-time dependency. The server uses the
## workspace's `node_modules/typescript` (6.x or older), or the path an
## editor passes as `initializationOptions.tsserver.path` /
## `tsserver.fallbackPath`. Nixpkgs patches a TypeScript 5 `tsserver.js`
## in as the fallback path; this recipe does not patch.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/ty/typescript-language-server/package.nix`: pnpm 12
## (`fetchPnpmDeps`), installs `lib/cli.mjs` alone with a node wrapper, and
## patches the fallback tsserver path (`default-fallbackTsserverPath.diff`).
## Spack has no package. Neither exposes build options.

import repro_project_dsl
import repro_dsl_stdlib/constructors

const
  TypescriptLanguageServerVersion* = "6.1.0"
  TypescriptLanguageServerSourceUrl* =
    "https://github.com/typescript-language-server/typescript-language-server/archive/refs/tags/v" &
    TypescriptLanguageServerVersion & ".tar.gz"
  TypescriptLanguageServerSourceSha256* =
    "6d02386bedfc0cc014a702ab6b176d44ac7a8eef84adb19a1661229178418797"

package typescriptLanguageServerSource:
  versions:
    "6.1.0":
      sourceRevision = "v" & TypescriptLanguageServerVersion
      sourceUrl = TypescriptLanguageServerSourceUrl
      sourceRepository =
        "https://github.com/typescript-language-server/typescript-language-server.git"

  fetch:
    url: TypescriptLanguageServerSourceUrl
    sha256: TypescriptLanguageServerSourceSha256
    # The tag archive's single top-level directory is
    # `typescript-language-server-6.1.0/`.
    extractStrip: 1

  nativeBuildDeps:
    # `node` is what the `from-source-npm` convention recognises; `npm`
    # ships inside it. Upstream's `engines` asks for node >= 22.22.2.
    "node >=22"
    "npm >=10"

  config:
    discard

  executable `typescript-language-server`:
    discard

  build:
    setCurrentOwningPackageOverride("typescriptLanguageServerSource")
    try:
      # `build` is `rimraf lib && rollup --config rollup.config.ts`, which
      # writes the self-contained `lib/cli.mjs` (and its source map).
      let pkg = node_package(bundleScript = "build",
                             entry = "lib/cli.mjs",
                             name = "typescript-language-server",
                             extraEnv = @[("npm_config_legacy_peer_deps",
                                           "true")],
                             ignoreScripts = true)
      discard pkg.executable("typescript-language-server")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "node >=22"
