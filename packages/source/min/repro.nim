## `min` from source -- min, the functional, concatenative programming
## language and shell (h3rald/min), built with the catalog's Nim fork.
##
## ## What the version pins
##
## 0.48.1, tag `v0.48.1` (commit `cee53a9d`, 2026-06-18) of
## `git.sr.ht/~h3rald/min`, where upstream moved the project on 2026-06-16
## and where the nimble package index points; the GitHub repository stops
## at 0.48.0. 0.48.1 re-releases 0.48.0 under upstream's new version
## scheme: the same commit is also tagged `5600`, and `min.yml` says
## `version: 5600`, which is what `min -v` prints instead of `0.48.1`: an
## upstream quirk, not the build's. Nothing under `minpkg/` differs from
## 0.48.0.
##
## Upstream publishes no checksum for a source archive, so the source is a
## `git archive --format=tar` of that commit, fetched with git
## (`../nimble_vendor.nim`). Its SHA-256 below was taken from bytes
## downloaded with git (git 2.43.0); the commit's tree is `MinTreeId`.
## Not built.
##
## ## The dependency closure
##
## `nimble-vendor.manifest` beside this file pins what the build imports.
## min publishes no `nimble.lock`; each package is the highest release in
## the range `min.nimble` gives (htmlparser v0.1.0, minline v0.1.3,
## nimquery v2.0.1, zippy 0.5.14). Nixpkgs' last min recipe (0.45.0, see
## below) pinned the same nimquery and zippy, and minline v0.1.2 from the
## GitHub mirror, whose `minline.nim` is byte-identical to v0.1.3's; this
## recipe takes minline from sourcehut, beside min itself. htmlparser, a
## requirement added after 0.45.0, has no Nixpkgs pin. `checksums`, also
## required, is imported only by a build without link-time OpenSSL, so it
## is not fetched.
##
## ## How it is built, and the prior art
##
## Nixpkgs removed `min` on 2026-10-19 because it depends on PCRE1
## (`pkgs/top-level/aliases.nix` at `ccbbe7c0`, master on 2026-12-10); its
## last recipe is `pkgs/by-name/mi/min/package.nix` at nixos-26.05
## (`1a679097`), for 0.45.0. Spack has no min
## (`repos/spack_repo/builtin/packages` of spack-packages at `6421b5b7`).
## This recipe follows that Nixpkgs recipe:
##
## * min's sources link vendored prebuilt archives (`minpkg/vendor`:
##   PCRE 8.44, OpenSSL 4.0.0, built against musl) through `{.passL.}`
##   pragmas, and on x86_64 Linux those pragmas also link the whole
##   executable `-static`. Nixpkgs deletes every `*.a` and replaces each
##   `{.passL: ....}` in `minpkg/lib` with `discard`; the build does the
##   same to a copy of the tree, and refuses a copy in which a `passL`
##   survives.
## * PCRE1 and OpenSSL are linked when the executable is: `libpcre.so.1`
##   from the catalog's `pcre` (8.45; `min.nims` always sets
##   `--dynlibOverride:pcre`), `libssl.so.3` and `libcrypto.so.3` from the
##   catalog's `openssl`. Nixpkgs linked OpenSSL the same way through its
##   patched Nim. min 0.45 linked OpenSSL whenever `-d:ssl` was set; 0.48
##   does only with `-d:static` too, so the build passes `-d:release
##   -d:ssl -d:useOpenSsl3 -d:static`, the flags of upstream's default
##   build task (`tasks/build.min`). `-d:static` also selects the
##   OpenSSL-backed `crypto` module (md4, the sha2 family, aes) that
##   upstream's tests expect. With the `passL` pragmas gone, nothing in the
##   build is static.
## * `-d:release` and `min.nims` (beside `min.nim`, read by the compiler):
##   `--opt:size --mm:orc --threadAnalysis:off`. `min.nims` switches the C
##   compiler to `musl-gcc` whenever one is on the PATH; the build names
##   `gcc` on the command line, which wins over the configuration.
##
## PCRE1 is end-of-life: 8.45 (2021) is its final release. min's regular
## expressions still need it, so this recipe carries the risk that made
## Nixpkgs drop min.
##
## Neither Nixpkgs nor Spack exposes a build option for min, so none is
## mirrored. min writes `~/.min_history`, `~/.min_symbols` and `~/.minrc`
## on its first evaluation; `min -v` writes nothing.

import repro_project_dsl

import ../nimble_vendor
import ../source_recipe_paths

const
  MinVersion* = "0.48.1"
  MinSource* = NimbleSource(name: "min",
    url: "https://git.sr.ht/~h3rald/min", version: "v" & MinVersion,
    commit: "cee53a9dbe5fc3dee350ec4e26814375e892a790",
    sha256: "4a234fff21588a521a147daebb171c5f338f29727e7402e490a0af55082fd08f",
    srcDir: ".")
  MinTreeId* = "804f6578e78c5e29b8c200fc2d2d301ce0251ac5"
    ## `git rev-parse v0.48.1^{tree}`: what the archive digest is checked
    ## against first if a git upgrade ever changes the archive's bytes.
  MinVendoredLinkPatch* =
    "find . -name '*.a' -delete; " &
    "find minpkg/lib -name '*.nim' -exec " &
    "sed -i 's|{\\.passL:.*\\.}|discard|g' {} +; " &
    "if grep -rn --include='*.nim' 'passL' .; then " &
    "echo 'min: a vendored link flag survived the patch' >&2; exit 1; fi"
    ## Nixpkgs' `prePatch` for min, and the check that it left no `passL`.
  MinApplication* = NimApplication(packageName: "minSource", name: "min",
    source: MinSource, mainModule: "min.nim",
    nimArgs: @["-d:release", "-d:ssl", "-d:static", "-d:useOpenSsl3",
      "--dynlibOverride:pcre", "--dynlibOverride:ssl",
      "--dynlibOverride:crypto", "--gcc.exe:gcc", "--gcc.linkerexe:gcc"],
    binaries: @[("min", "min")],
    patchScript: MinVendoredLinkPatch,
    patchTools: @["find", "sed", "grep"])

proc minLinkArgs*(pcrePrefix, opensslPrefix: string): seq[string] =
  ## The linker flags for the catalog's PCRE and OpenSSL installed under
  ## the two `usr` prefixes. OpenSSL's `Configure` installs into `lib64`
  ## on a 64-bit Linux build host unless told otherwise, and into `lib`
  ## for a zig target, so both are searched.
  @["--passL:-L" & pcrePrefix & "/lib", "--passL:-lpcre",
    "--passL:-L" & opensslPrefix & "/lib64",
    "--passL:-L" & opensslPrefix & "/lib", "--passL:-lssl",
    "--passL:-lcrypto"]

package minSource:
  versions:
    "0.48.1":
      sourceRevision = MinSource.commit
      sourceUrl = MinSource.url
      sourceRepository = MinSource.url

  nativeBuildDeps:
    ## The catalog's Nim fork compiles it, natively or for a target.
    "nim >=2.3"
    "gcc >=11"
    ## zig is the C toolchain of a cross build (`cross_zig`).
    "zig >=0.13 <0.14"
    "cp"
    "mkdir"
    "rm"
    ## What the patch of the vendored link flags runs.
    "find"
    "sed"
    "grep"
    ## What each pinned git fetch runs (`../nimble_vendor.nim`).
    "git"
    "sha256sum"
    "tar"
    "mv"

  buildDeps:
    ## What the executable links.
    "pcre"
    "openssl >=3.0"

  config:
    discard

  executable min:
    discard

  build:
    setCurrentOwningPackageOverride("minSource")
    try:
      var app = MinApplication
      app.nimArgs.add(minLinkArgs(sourcePackageInstallPath("pcre", "usr"),
        sourcePackageInstallPath("openssl", "usr")))
      emitNimApplication(app)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "pcre"
    "openssl >=3.0"
