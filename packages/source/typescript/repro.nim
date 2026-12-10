## `typescript` from source: TypeScript 7, the native compiler.
##
## TypeScript 7.0 (microsoft/TypeScript, Apache-2.0) is the Go port of the
## compiler, so this recipe uses the Go template (`go_package`, as geth and
## prysm do), not the npm one. The npm package `typescript@7.0.2` is a small
## JavaScript shim that execs a prebuilt native binary from a per-platform
## package (`@typescript/typescript-linux-x64`, ...); this recipe builds that
## binary from the tagged source instead.
##
## It installs one command, `tsc` (upstream's `cmd/tsgo`, installed under
## the name the npm package and nixpkgs give it). `tsc --version` prints
## `Version 7.0.2`, and `tsc --lsp --stdio` is TypeScript's own language
## server. There is no `tsserver.js` in TypeScript 7, so
## `typescript-language-server`, which drives `tsserver.js`, does not use
## this package (see that recipe).
##
## ## What the version pins
##
## 7.0.2, the npm `latest` (published 2026-07-08), at tag `v7.0.2` (commit
## 1e4744d6). The archive's SHA-256 was NOT taken from a download: GitHub's
## archive endpoints refused this environment. It was computed over
## `git archive --format=tar --prefix=TypeScript-7.0.2/ v7.0.2 | gzip -cn`
## of the tag fetched with plain git, the procedure that reproduces GitHub's
## own tag archives (checked against the downloaded digests the gemini-cli
## and addlicense recipes pin). The fetch verifies it, so a mismatch fails
## the first build that downloads the archive.
##
## ## Why two components of strip
##
## The repository keeps the JavaScript compiler's tree at its root (its
## `package.json` still says 6.0.0) and the Go module in `tsc/`
## (`github.com/microsoft/typescript-go`, `go 1.26`); there is no `go.work`
## at the root. `go_package` runs in the extracted root, so the archive is
## extracted with `extractStrip: 2`, which lands `tsc/go.mod`, `tsc/cmd` and
## `tsc/internal` at `src/`. The same strip drops the root's own files and
## merges the root's other top-level directories (`src/`, `tests/`,
## `scripts/`, ...) into `src/` beside them. Checked on this tag: no path
## from outside `tsc/` lands on `go.mod`, `go.sum`, `cmd/` or `internal/`,
## and none of them holds a `.go` file, so the Go build sees exactly the
## module in `tsc/`. The only path two directories share is
## `tsconfig.json`, which the Go build does not read.
##
## Checked by hand on 2026-12-10 (not by `repro build`): the archive
## extracted this way, `go mod download all` and then an offline
## (`GOPROXY=off`) `CGO_ENABLED=0 go build -trimpath -ldflags "-s -w"
## ./cmd/tsgo` with go.dev's Go 1.26.10 built a 27.9 MB `tsc` in under two
## minutes on 4 vCPU. It printed `Version 7.0.2`, reported a type error,
## and answered an LSP `initialize` on `--lsp --stdio`.
##
## ## Build options
##
## * Embedded libraries (upstream's default). The 108 `lib.*.d.ts` files in
##   `internal/bundled/libs` are compiled into the executable. Nixpkgs
##   builds with `-tags noembed` instead, so that an editor's
##   go-to-definition into a lib file opens a real file; a `noembed` binary
##   reads the libs from its own directory and panics on every command,
##   `--version` included, when they are absent. `go_package` installs only
##   `usr/bin`, so this recipe keeps the embedded build.
## * `-ldflags "-s -w"` and cgo off, as nixpkgs and upstream's release
##   build do. The version string is `internal/core.version`'s default,
##   already `7.0.2` at the tag.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/ty/typescript_7/package.nix`: `buildGo126Module`,
## `modRoot = "tsc"`, `subPackages = [ "cmd/tsgo" ]`, `tags = [ "noembed" ]`,
## CGO off, `-s -w`, libs copied to `lib/typescript`, `tsgo` installed as
## `tsc`. nixpkgs keeps TypeScript 5 (`typescript_5`, the npm build) beside
## it. Spack's `typescript` (5.8.3, 5.3.2) runs `npm install --global` on
## the GitHub archive; it has no Go package and no variants.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TypescriptVersion* = "7.0.2"
  TypescriptCommit* = "1e4744d68260a7cb91b62b12edc3f6a2187faaf1"
    ## The commit `refs/tags/v7.0.2` names.
  TypescriptSourceUrl* =
    "https://github.com/microsoft/TypeScript/archive/refs/tags/v" &
    TypescriptVersion & ".tar.gz"
  TypescriptSourceSha256* =
    "8472f284b1465f5c4826a64c88853eccba667446f31a435ed1d0b28d373dbc0b"

package typescriptSource:
  versions:
    "7.0.2":
      sourceRevision = "v" & TypescriptVersion
      sourceUrl = TypescriptSourceUrl
      sourceRepository = "https://github.com/microsoft/TypeScript.git"

  fetch:
    url: TypescriptSourceUrl
    sha256: TypescriptSourceSha256
    # `TypeScript-7.0.2/tsc/` is the Go module; see "Why two components of
    # strip" above.
    extractStrip: 2

  nativeBuildDeps:
    # `tsc/go.mod` says `go 1.26`: a minimum toolchain, which the catalog's
    # go.dev 1.26 archives satisfy (the pinned nixpkgs' Go is 1.25). cgo is
    # off, so no C compiler is involved.
    "go >=1.26"

  config:
    discard

  executable tsc:
    discard

  build:
    setCurrentOwningPackageOverride("typescriptSource")
    try:
      let pkg = go_package(
        binaryName = "tsc",
        mainPackage = "./cmd/tsgo",
        ldflags = "-s -w",
        cgo = false)
      discard pkg.executable("tsc")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
