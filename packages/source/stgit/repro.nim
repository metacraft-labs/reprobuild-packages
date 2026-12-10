## `stgit` from source: Stacked Git, the `stg` command.
##
## StGit keeps a stack of patches on top of a git branch. It reads the
## repository through the `gix` crates, and it runs the `git` executable for
## everything that writes (apply, commit-tree, merges, format-patch, ...),
## so `git` is a runtime dependency of the command rather than a build one.
## Upstream asks for git 2.2.0 or newer.
##
## ## Provenance
##
## 2.7.0, the latest release (tag `v2.7.0`, published to crates.io on
## 2026-10-12). The source is the crates.io `.crate`. Its SHA-256 is the
## `cksum` that crates.io's index publishes for 2.7.0, and the bytes
## downloaded on 2026-12-10 hash to the same value. Built in the cloud
## sandbox (V2) on 2026-12-10: a path-mode build with the host's cargo and
## rustc 1.97.0 and GCC 15.2.0, whose `stg --version` printed
## `Stacked Git 2.7.0`. The executable needs only libc and libgcc_s: no
## libcurl and no OpenSSL.
##
## ## Features: none of the defaults
##
## Upstream has one cargo feature, `import-url`, on by default. It adds
## `stg import --url` through the `curl` crate, and with it libcurl (found
## through pkg-config or compiled from the bundled copy), OpenSSL and zlib:
## C code, a pkg-config lookup and an OpenSSL the build has to find. It
## also initialises curl before `main` on every `stg` command, a cost the
## 2.0 changelog calls measurable. Upstream's own Linux packages (the static
## musl `.deb` and `.rpm`) are built with `--no-default-features`, and so
## is this recipe. The closure that is then compiled is pure Rust, and
## `stg import` has no `-u`/`--url` option: the command rejects it as an
## unexpected argument, although the help text still mentions it. Nixpkgs
## (`pkgs/by-name/st/stgit`) builds the default features against its curl.
## This recipe follows upstream's packages instead: a from-source build
## would otherwise need a C TLS stack for one rarely used subcommand. Spack
## has no stgit package.
##
## ## What is not built
##
## The man pages: their sources (`Documentation/`) are not in the published
## crate, and building them needs asciidoc or asciidoctor, xmlto and the
## DocBook stylesheets. The shell completions are printed by the built
## binary (`stg completion bash|fish|zsh`) rather than installed.
##
## ## The version stamp
##
## `build.rs` runs `git describe` in whatever repository encloses the build
## directory and, unless HEAD sits exactly on the release tag, embeds that
## repository's commit hash in `stg --version`. The extracted crate sits
## inside this catalog's checkout, so the cargo steps run with `GIT_DIR`
## pointing at no repository: every probe fails, which `build.rs` tolerates,
## and the binary reports plain `Stacked Git 2.7.0`.
##
## ## The closure
##
## `cargo-vendor.manifest` pins the 178 crates of the crate's own
## `Cargo.lock`, generated with
##
##     nim r tools/cargo_vendor_manifest.nim <extracted>/Cargo.lock \
##       packages/source/stgit/cargo-vendor.manifest
##
## Cargo resolves the whole lock whatever the features, so the curl,
## OpenSSL and zlib crates are vendored although none of them is compiled.
## The lock pins `serde` 1.0.229, which crates.io has since yanked;
## `--locked` builds accept a yanked version the lock already names, and
## the archive is still served.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  StgitVersion* = "2.7.0"
  StgitCrateUrl* =
    "https://static.crates.io/crates/stgit/stgit-" & StgitVersion & ".crate"
  StgitCrateSha256* =
    "6ec086f9120d8f7199c6b0d710ddd42b4bd04b248aa3eb099f76208603b7fc63"
  StgitNoDefaultFeatures* = true
    ## Leaves out `import-url` and with it curl, OpenSSL and zlib (see the
    ## header).
  StgitEnv* = @[("GIT_DIR", "/dev/null")]
    ## Makes `build.rs`'s `git describe` find no repository, so no enclosing
    ## checkout's commit hash reaches `stg --version`.

package stgitSource:
  versions:
    "2.7.0":
      sourceRevision = "v" & StgitVersion
      sourceUrl = StgitCrateUrl
      sourceRepository = "https://github.com/stacked-git/stgit.git"

  fetch:
    url: StgitCrateUrl
    sha256: StgitCrateSha256
    extractStrip: 1

  nativeBuildDeps:
    # The Rust half of the toolchain. The crate declares rust-version 1.88.
    "cargo >=1.92"
    "rustc >=1.92"
    when not defined(windows):
      # Without `import-url` no crate compiles C, but rustc still links the
      # executable through `cc` from PATH on gnu and darwin targets. On the
      # msvc target the linker comes from the ambient MSVC environment.
      "gcc >=11"

  config:
    discard

  executable stg:
    discard

  build:
    setCurrentOwningPackageOverride("stgitSource")
    try:
      let pkg = cargo_package(
        noDefaultFeatures = StgitNoDefaultFeatures,
        extraEnv = StgitEnv)
      discard pkg.executable("stg")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # `stg` runs `git` for every operation that writes.
    "git >=2.2"
