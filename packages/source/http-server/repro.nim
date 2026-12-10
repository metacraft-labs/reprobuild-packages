## `http-server` from source: http-server, a static HTTP server you run from
## the command line.
##
## ## The source
##
## http-server runs from its own JavaScript (`bin/http-server` loading
## `lib/`) with no build step. The source is the archive upstream published
## to the npm registry for 14.1.1. Its files are those of the `v14.1.1` tag
## (commit af0ac3e4b9bd5fff55337aee32bf37f6116c7b4f, which the registry
## records as the release's `gitHead`) for every path the package ships (its
## `files` list: `bin`, `lib`, `doc`, the licence and the README). The
## registry archive is used rather than GitHub's tag tarball because the
## registry publishes a digest for it and GitHub publishes none for the
## tarballs it generates.
##
## The SHA-256 below is of the archive downloaded from the registry URL,
## after its SHA-512 was checked against the registry's published
## `integrity` (`sha512-+cbxadF40UXd9T01zUHgA+rlo2Bg1Srer4+B4NwIHdaGxAGGv59nYR
## nGGDJ9LBk7alpS0US+J+bLLdQOOkJq4A==`); upstream publishes no SHA-256 of its
## own. Built in the cloud sandbox (V2).
##
## ## The build
##
## `npm_tree_package` (`../npm_tree_package.nim`): fetch the archive, vendor
## the committed closure into a private npm cache, run
## `npm ci --omit=dev --ignore-scripts` offline in the release's own tree and
## install that tree at `usr/lib/node_modules/http-server/` with an
## `http-server` launcher, and the man page (the package's `man` entry) at
## `usr/share/man/man1/`. `test_http_server_source.nim` checks that the
## production closure is plain JavaScript, so skipping scripts skips nothing
## the command needs.
##
## Upstream's own lock is not usable: it is a version 2 lock in which 507
## of its 683 entries have no `resolved` URL, which an offline install
## needs, and the release does not carry it.
## `npm-build-closure.package-lock.json` is the lock npm 11.11.0 resolves
## for the release's own `package.json` as of its publication, run in the
## extracted archive:
##
##     npm install --package-lock-only --ignore-scripts \
##       --before=2022-05-31T21:34:27.707Z
##
## It records the development dependencies too, because `npm ci` refuses a
## lock that does not match `package.json`, but only the production closure is
## installed or downloaded. `npm-build-closure.manifest` pins exactly that
## closure, 38 archives, each checked against the lock's SHA-512 before its
## SHA-256 was taken:
##
##     nim c -r tools/npm_closure_manifest.nim \
##       --lock=packages/source/http-server/npm-build-closure.package-lock.json \
##       --out=packages/source/http-server/npm-build-closure.manifest \
##       --expect=http-server@14.1.1 --project-build \
##       --lock-source='<the command above>'
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/ht/http-server/package.nix`, the same at
## addf7cf5f383a3101ecfba091b98d0a1263dc9b8 and
## c97f32be9dc64cd8212db76c53960275379b752c (14.1.1): `buildNpmPackage` from
## the tag, with a patch that replaces upstream's lock by a regenerated one
## for the same reason, and no build (`dontNpmBuild`). This recipe follows it:
## the same files, a lock of its own, a production install and no build. It
## differs in taking the files from the registry archive (above) and in
## resolving its lock as of the release date. nixpkgs' expression takes no
## override arguments, and Spack has no http-server package (spack-packages
## 235819641ce9e520aed7c9bcabf1a82c5d67d9aa,
## `repos/spack_repo/builtin/packages/`), so the recipe has no configurables.

import repro_project_dsl
import repro_dsl_stdlib/types/package_result

import ../npm_tree_package

const
  HttpServerVersion* = "14.1.1"
  HttpServerSourceUrl* =
    "https://registry.npmjs.org/http-server/-/http-server-" &
    HttpServerVersion & ".tgz"
  HttpServerSourceSha256* =
    "9e1ceb265d09a4d86dcf509cb4ba6dcd2e03254b1d13030198766fe3897fd7a5"
  HttpServerSourceRepository* = "https://github.com/http-party/http-server"
  HttpServerSourceCommit* = "af0ac3e4b9bd5fff55337aee32bf37f6116c7b4f"
    ## The commit the `v14.1.1` tag names.
  HttpServerNodeRequirement* = "node >=12"
    ## `engines.node`.
  HttpServerNativeBuildDeps* = [HttpServerNodeRequirement, "npm >=10"]
  HttpServerCommands*: array[1, NpmTreeCommand] = [
    (name: "http-server", script: "bin/http-server")]
  HttpServerManPages* = ["doc/http-server.1"]
    ## The package's `man` entry.

package httpServerSource:
  versions:
    "14.1.1":
      sourceRevision = "v" & HttpServerVersion
      sourceUrl = HttpServerSourceUrl
      sourceRepository = HttpServerSourceRepository

  fetch:
    url: HttpServerSourceUrl
    sha256: HttpServerSourceSha256
    # An npm archive's single top-level directory is `package/`.
    extractStrip: 1

  nativeBuildDeps:
    # `node` is what the `from-source-npm` convention recognises; it runs
    # `npm ci`, which ships with it.
    "node >=12"
    "npm >=10"

  buildDeps:
    ## Nothing is compiled.
    discard

  config:
    discard

  executable `http-server`:
    ## Serves a directory over HTTP.
    discard

  build:
    setCurrentOwningPackageOverride("httpServerSource")
    try:
      let pkg = npm_tree_package(HttpServerCommands, name = "http-server",
                                 manPages = HttpServerManPages)
      discard pkg.executable("http-server")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "node >=12"
