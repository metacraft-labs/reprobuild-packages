## `npm-check-updates` from source: npm-check-updates (`ncu`), which finds
## newer versions of a project's npm dependencies than its `package.json`
## allows.
##
## ## The source
##
## npm-check-updates is written in TypeScript and released as a bundle that
## `vite build` makes from it, so the source is the `v23.1.1` tag (commit
## 161014ec672069303ce6595a4b8663f1245c0db9) rather than the bundle the npm
## registry serves. GitHub publishes no digest for the tarballs it generates,
## so the commit is fetched with git and pinned by the SHA-256 of its
## `git archive --format=tar` output, the form the fetch produces. That digest
## was taken over the archive of a fresh depth-1 fetch of the commit, made
## exactly as the recipe's fetch makes it; upstream publishes no digest of
## its own. Built in the cloud sandbox (V2).
##
## ## The build
##
## `npm_tree_package` (`../npm_tree_package.nim`) with upstream's build
## script: fetch the commit, vendor the committed closure into a private npm
## cache, run `npm ci --ignore-scripts` offline in the source tree (the
## development dependencies included: they are the build), run
## `npm run build` (`vite build`), and install what `npm pack` would ship --
## `build/`, `package.json`, the README and the licence -- at
## `usr/lib/node_modules/npm-check-updates/`, with an `ncu` and an
## `npm-check-updates` launcher, the two commands of its `bin` field. The
## package has no production dependencies: the bundle carries them, so
## nothing else is installed.
##
## `npm-build-closure.package-lock.json` is upstream's own lock at the tag,
## unchanged (git blob 035a72b7b9978d0ac2cc402766e7a046c3e2ceeb);
## `npm-build-closure.manifest` pins the 921 archives `npm ci` installs from
## it on x86_64 Linux with glibc, each checked against the lock's SHA-512
## before its SHA-256 was taken. Several are prebuilt native bindings of
## build tools (rolldown's and lightningcss's, for that platform), as the
## catalog's other npm builds use esbuild's; none of them is installed with
## the package. Install scripts are not run. The project's own `prepare`
## script only points git at its hooks, and the three development
## dependencies that declare one do not take part in the build (`fsevents` is
## macOS-only, `unrs-resolver` serves the linter, `yarn` the tests).
##
##     nim c -r tools/npm_closure_manifest.nim \
##       --lock=packages/source/npm-check-updates/npm-build-closure.package-lock.json \
##       --out=packages/source/npm-check-updates/npm-build-closure.manifest \
##       --expect=npm-check-updates@23.1.1 --project-build --with-dev \
##       --platform=linux-x64-glibc --lock-source='<the lock above>'
##
## The project's `.npmrc` sets `engine-strict`, so `npm ci` refuses a Node.js
## outside the package's `engines` range (`^22.22.2 || ^24.15.0 || >=26.0.0`);
## `node >=22.22.2` below is the nearest range the catalog's requirements
## express, and Node.js 23 and 24.0 to 24.14 still fail at `npm ci`.
##
## The result is not byte-identical to the registry's 23.1.1 archive, and is
## not meant to be: that bundle embeds older dependencies than the tag's lock
## pins (`spawn-please` 3.0.0, where the tag requires `^4.0.0`), so it was not
## built from this tree.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/np/npm-check-updates/package.nix` at
## c97f32be9dc64cd8212db76c53960275379b752c (23.1.0; at
## addf7cf5f383a3101ecfba091b98d0a1263dc9b8 it packages 19.1.0):
## `buildNpmPackage` from the tag with upstream's lock, the `prepare` script
## deleted, and `npm run build`. This recipe follows it: the same source,
## lock and build. It differs in not running install scripts at all (rather
## than deleting `prepare`) and in installing only what `npm pack` ships,
## where nixpkgs installs the pruned tree, which has no production
## dependencies either.
## nixpkgs' expression takes no override arguments, and Spack has no
## npm-check-updates package (spack-packages
## 235819641ce9e520aed7c9bcabf1a82c5d67d9aa,
## `repos/spack_repo/builtin/packages/`), so the recipe has no configurables.

import repro_project_dsl
import repro_dsl_stdlib/types/package_result

import ../npm_tree_package

const
  NcuVersion* = "23.1.1"
  NcuSourceRepository* = "https://github.com/raineorshine/npm-check-updates"
  NcuSourceGitUrl* = NcuSourceRepository & ".git"
  NcuSourceCommit* = "161014ec672069303ce6595a4b8663f1245c0db9"
    ## The commit the `v23.1.1` tag names.
  NcuSourceSha256* =
    "9c51aff64b93c56de695b9ea8293a126c2c45a3e3a0b6f15162e762f77b8bbdf"
    ## Of `git archive --format=tar` of the commit.
  NcuNodeRequirement* = "node >=22.22.2"
    ## `engines.node` is `^22.22.2 || ^24.15.0 || >=26.0.0`.
  NcuNativeBuildDeps* = [NcuNodeRequirement, "npm >=10"]
  NcuCommands*: array[2, NpmTreeCommand] = [
    (name: "ncu", script: "build/cli.js"),
    (name: "npm-check-updates", script: "build/cli.js")]
  NcuBuildScript* = "build"
  NcuDelivered* = ["package.json", "README.md", "LICENSE", "build"]
    ## What `npm pack` ships: the `files` list (`build`) and the files npm
    ## always includes.

package npmCheckUpdatesSource:
  versions:
    "23.1.1":
      sourceRevision = "v" & NcuVersion
      sourceUrl = NcuSourceGitUrl
      sourceRepository = NcuSourceRepository

  fetch:
    gitUrl: NcuSourceGitUrl
    gitRevision: NcuSourceCommit
    sha256: NcuSourceSha256
    # `git archive` has no top-level directory: the tree lands at `src/`.
    extractStrip: 0

  nativeBuildDeps:
    # `node` is what the `from-source-npm` convention recognises; it runs
    # `npm ci` and the build, and npm ships with it.
    "node >=22.22.2"
    "npm >=10"

  buildDeps:
    ## Nothing is compiled for the target: the build is JavaScript.
    discard

  config:
    discard

  executable ncu:
    ## Upgrades a project's `package.json` dependency ranges.
    discard

  executable `npm-check-updates`:
    ## The same command under the package's name.
    discard

  build:
    setCurrentOwningPackageOverride("npmCheckUpdatesSource")
    try:
      let pkg = npm_tree_package(NcuCommands, name = "npm-check-updates",
                                 buildScript = NcuBuildScript,
                                 delivered = NcuDelivered)
      discard pkg.executable("ncu")
      discard pkg.executable("npm-check-updates")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "node >=22.22.2"
