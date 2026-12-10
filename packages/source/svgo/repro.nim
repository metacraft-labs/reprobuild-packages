## `svgo` from source: SVGO, the Node.js tool that optimizes SVG files.
##
## ## The source
##
## The `svgo` command runs from SVGO's own JavaScript (`bin/svgo.js` loading
## `lib/` and `plugins/`) with no build step. The source is the archive
## upstream publishes to the npm registry for 4.1.0. Its `bin`, `lib` and
## `plugins` are the files of the `v4.1.0` tag (commit
## 5765cbe4e0a930dca648c6b81d335b1522cd7375). It also carries `dist/` and
## `types/`, which upstream builds at release time (rollup bundles for
## CommonJS and browsers, and TypeScript declarations) and the tag does not
## hold; this recipe leaves them out of the install, because it does not
## build them and the command does not load them. The registry archive is
## used rather than GitHub's tag tarball because the registry publishes a
## digest for it and GitHub publishes none for the tarballs it generates.
##
## The SHA-256 below is of the archive downloaded from the registry URL,
## after its SHA-512 was checked against the registry's published
## `integrity` (`sha512-bkxnTg1kSU0guhIBmibA6UUhrQmPVA1XsQLN+ylCd+UWzbnLkySOcX
## pyk1mrl05f+pcaCx2eHb+sp6BgMZWX+Q==`); upstream publishes no SHA-256 of its
## own. Built in the cloud sandbox (V2).
##
## ## The build
##
## `npm_tree_package` (`../npm_tree_package.nim`): fetch the archive, vendor
## the committed closure into a private npm cache, run
## `npm ci --omit=dev --ignore-scripts` offline in the release's own tree,
## drop `dist/` and `types/`, and install the tree at
## `usr/lib/node_modules/svgo/` with an `svgo` launcher.
## `test_svgo_source.nim` checks that the production closure is plain
## JavaScript, so skipping scripts skips nothing the command needs.
##
## Upstream resolves its dependencies with pnpm, and the release carries no
## lock. `npm-build-closure.package-lock.json` is the lock npm 11.11.0
## resolves for the release's own `package.json` as of its publication, run
## in the extracted archive:
##
##     npm install --package-lock-only --ignore-scripts \
##       --before=2026-08-24T12:10:36.576Z
##
## It records the development dependencies too, because `npm ci` refuses a
## lock that does not match `package.json`, but only the production closure is
## installed or downloaded. `npm-build-closure.manifest` pins exactly that
## closure, 18 archives, each checked against the lock's SHA-512 before its
## SHA-256 was taken:
##
##     nim c -r tools/npm_closure_manifest.nim \
##       --lock=packages/source/svgo/npm-build-closure.package-lock.json \
##       --out=packages/source/svgo/npm-build-closure.manifest \
##       --expect=svgo@4.1.0 --project-build \
##       --lock-source='<the command above>'
##
## Upstream's pnpm workspace also patches `sax` 1.6.1 to drop its Node.js
## stream API, so that the browser bundle does not pull in Node's `stream`.
## SVGO uses only the parser, and the package as npm installs it depends on
## `sax` unpatched; so does this build.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/sv/svgo/package.nix`. At
## addf7cf5f383a3101ecfba091b98d0a1263dc9b8 (4.0.0) it installs the tag's
## `bin`, `lib` and `plugins`, `package.json` and the production
## `node_modules` (from a yarn offline cache) with a wrapper, and builds
## nothing: this recipe delivers the same tree. At
## c97f32be9dc64cd8212db76c53960275379b752c (4.1.0) it also builds `dist/`
## and `types/` with upstream's pnpm lock, prunes the development
## dependencies and deletes dangling links. This recipe does not build them,
## because they need the whole development closure (about 350 more archives)
## and serve only `require("svgo")`, browsers and TypeScript, not the
## command. The link clean-up is the helper's. Neither expression takes
## override arguments, and Spack has no SVGO package (spack-packages
## 235819641ce9e520aed7c9bcabf1a82c5d67d9aa,
## `repos/spack_repo/builtin/packages/`), so the recipe has no configurables.

import repro_project_dsl
import repro_dsl_stdlib/types/package_result

import ../npm_tree_package

const
  SvgoVersion* = "4.1.0"
  SvgoSourceUrl* =
    "https://registry.npmjs.org/svgo/-/svgo-" & SvgoVersion & ".tgz"
  SvgoSourceSha256* =
    "6646ae27350d38dc2f08e708ee64b885b9746775ef7c8091f171d94052a333a6"
  SvgoSourceRepository* = "https://github.com/svg/svgo"
  SvgoSourceCommit* = "5765cbe4e0a930dca648c6b81d335b1522cd7375"
    ## The commit the `v4.1.0` tag names.
  SvgoNodeRequirement* = "node >=16"
    ## `engines.node`.
  SvgoNativeBuildDeps* = [SvgoNodeRequirement, "npm >=10"]
  SvgoCommands*: array[1, NpmTreeCommand] = [
    (name: "svgo", script: "bin/svgo.js")]
  SvgoPrebuiltPaths* = ["dist", "types"]
    ## What the release archive carries prebuilt and the install leaves out.

package svgoSource:
  versions:
    "4.1.0":
      sourceRevision = "v" & SvgoVersion
      sourceUrl = SvgoSourceUrl
      sourceRepository = SvgoSourceRepository

  fetch:
    url: SvgoSourceUrl
    sha256: SvgoSourceSha256
    # An npm archive's single top-level directory is `package/`.
    extractStrip: 1

  nativeBuildDeps:
    # `node` is what the `from-source-npm` convention recognises; it runs
    # `npm ci`, which ships with it.
    "node >=16"
    "npm >=10"

  buildDeps:
    ## Nothing is compiled.
    discard

  config:
    discard

  executable svgo:
    ## Optimizes SVG files.
    discard

  build:
    setCurrentOwningPackageOverride("svgoSource")
    try:
      let pkg = npm_tree_package(SvgoCommands, name = "svgo",
                                 withoutPaths = SvgoPrebuiltPaths)
      discard pkg.executable("svgo")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "node >=16"
