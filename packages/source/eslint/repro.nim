## `eslint` from source: ESLint, the pluggable linter for JavaScript and
## TypeScript.
##
## ## The source
##
## ESLint runs from its own JavaScript: the release has no build step, and
## the `eslint` command is `bin/eslint.js` loading `lib/` and its
## dependencies from `node_modules`. The source is the archive upstream
## publishes to the npm registry for 10.16.0. Its files are those of the
## `v10.16.0` tag (commit e369c141c215a3a2a981bad443c3c0199bc6c0a5, which the
## registry records as the release's `gitHead`) for every path the package
## ships (its `files` list: `bin`, `conf`, `lib`, `messages`, the licence and
## the README). The registry archive is used rather than GitHub's tag tarball
## because the registry publishes a digest for it and GitHub publishes none
## for the tarballs it generates.
##
## The SHA-256 below is of the archive downloaded from the registry URL,
## after its SHA-512 was checked against the registry's published
## `integrity` (`sha512-Xu3PRLG/wCaZWZ20gkExUcNqL2mWWsXTR+Lln3Sof4Y9WuA678fH9h
## rlQ8B6UNwbTnsKdDdBYOd2jxtycXVTGQ==`); upstream publishes no SHA-256 of its
## own. Built in the cloud sandbox (V2).
##
## ## The build
##
## `npm_tree_package` (`../npm_tree_package.nim`): fetch the archive, vendor
## the committed closure into a private npm cache, run
## `npm ci --omit=dev --ignore-scripts` offline in the release's own tree and
## install that tree at `usr/lib/node_modules/eslint/` with an `eslint`
## launcher. `test_eslint_source.nim` checks that the production closure is
## plain JavaScript (no install script, native addon or platform constraint),
## so skipping scripts skips nothing the command needs.
##
## `npm-build-closure.package-lock.json` is the lock npm 11.11.0 resolves for
## the release's own `package.json` as of its publication, run in the
## extracted archive (a published package carries no lock of its own):
##
##     npm install --package-lock-only --ignore-scripts \
##       --before=2026-11-27T16:23:21.440Z
##
## It records the development dependencies too, because `npm ci` refuses a
## lock that does not match `package.json`, but only the production closure is
## installed or downloaded. `npm-build-closure.manifest` pins exactly that
## closure, 77 archives, each checked against the lock's SHA-512 before its
## SHA-256 was taken:
##
##     nim c -r tools/npm_closure_manifest.nim \
##       --lock=packages/source/eslint/npm-build-closure.package-lock.json \
##       --out=packages/source/eslint/npm-build-closure.manifest \
##       --expect=eslint@10.16.0 --project-build \
##       --lock-source='<the command above>'
##
## The lock has two links. ESLint's development dependency
## `"eslint": "file:."` makes `node_modules/eslint` a link to the project
## itself (it satisfies `@eslint-community/eslint-utils`' peer dependency);
## the generator's `--project-build` treats it as the tree being built, and the
## build removes it, since the installed package sits in `lib/node_modules/`
## where that peer finds it by name. `node_modules/eslint-config-eslint` links
## a development workspace the release does not ship; the production install
## does not create it.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/es/eslint/package.nix`, at
## c97f32be9dc64cd8212db76c53960275379b752c (10.16.0) and at
## addf7cf5f383a3101ecfba091b98d0a1263dc9b8 (9.39.1): `buildNpmPackage` from
## the tag, with a lock of its own made by `npm install --package-lock-only`,
## `--omit=dev` and no build; at c97f32be it also deletes the dangling
## development links afterwards. This recipe follows it: the same files, the
## same way of making the lock, the same production-only install and link
## clean-up. It differs only in taking the files from the registry archive
## (above). nixpkgs' expression takes no
## override arguments, and Spack has no ESLint package (spack-packages
## 235819641ce9e520aed7c9bcabf1a82c5d67d9aa,
## `repos/spack_repo/builtin/packages/`), so the recipe has no configurables.

import repro_project_dsl
import repro_dsl_stdlib/types/package_result

import ../npm_tree_package

const
  EslintVersion* = "10.16.0"
  EslintSourceUrl* =
    "https://registry.npmjs.org/eslint/-/eslint-" & EslintVersion & ".tgz"
  EslintSourceSha256* =
    "dd276c6ce30dce8c2a2ab63db48f814baa2f492e85e7b124d9976d7bb023b751"
  EslintSourceRepository* = "https://github.com/eslint/eslint"
  EslintSourceCommit* = "e369c141c215a3a2a981bad443c3c0199bc6c0a5"
    ## The commit the `v10.16.0` tag names.
  EslintNodeRequirement* = "node >=20.19"
    ## `engines.node` is `^20.19.0 || ^22.13.0 || >=24`.
  EslintNativeBuildDeps* = [EslintNodeRequirement, "npm >=10"]
  EslintCommands*: array[1, NpmTreeCommand] = [
    (name: "eslint", script: "bin/eslint.js")]

package eslintSource:
  versions:
    "10.16.0":
      sourceRevision = "v" & EslintVersion
      sourceUrl = EslintSourceUrl
      sourceRepository = EslintSourceRepository

  fetch:
    url: EslintSourceUrl
    sha256: EslintSourceSha256
    # An npm archive's single top-level directory is `package/`.
    extractStrip: 1

  nativeBuildDeps:
    # `node` is what the `from-source-npm` convention recognises; it runs
    # `npm ci`, which ships with it.
    "node >=20.19"
    "npm >=10"

  buildDeps:
    ## Nothing is compiled.
    discard

  config:
    discard

  executable eslint:
    ## Lints JavaScript, TypeScript and the other languages its plugins add.
    discard

  build:
    setCurrentOwningPackageOverride("eslintSource")
    try:
      let pkg = npm_tree_package(EslintCommands, name = "eslint")
      discard pkg.executable("eslint")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "node >=20.19"
