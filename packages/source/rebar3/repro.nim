## `rebar3` built from the upstream 3.28.1 release source.
##
## A from-source realization of the `rebar3` package that reprobuild's
## standard library defines (`repro_dsl_stdlib/packages/rebar3.nim`), not a
## second package. Upstream's only release assets are the built escript and
## its provenance attestation; there is no source tarball and no checksum
## for one.
##
## ## Source and digest
##
## The 3.28.1 tag (commit `bb0f19329970e3d37cdd3b7e799a45a7c36973be`,
## 2026-12-07), fetched by commit and packed with `git archive`. The SHA-256
## below is of that archive, computed from a clone made on 2026-12-10 with
## the same `git archive --format=tar HEAD` the fetch runs; upstream
## publishes none. The tree it holds hashes to the source hash nixpkgs pins
## for the same tag (`sha256-YQ1bkwddWuCbIJf8AAOpv44X431UgMtxzQQL6N71x9o=`).
##
## Not built: it needs an Erlang/OTP on `PATH`, and the erlang recipe was
## not built either. The smoke run is `rebar3 version`.
##
## ## Build
##
## `escript bootstrap`, as nixpkgs' `buildPhase` runs it. The bootstrap
## compiles rebar3 and every dependency from the tree's own `vendor/`, then
## escriptizes the result to `./rebar3`, a self-contained escript that runs
## on any OTP with `crypto`, `asn1` and `public_key` (upstream supports
## OTP 27 to 29). `REBAR_OFFLINE=1` keeps it from starting its HTTP client,
## and `HOME` is a fresh directory so no user-level `rebar.config` (and none
## of its plugins) is read.
##
## ## Prior art
##
## nixpkgs `pkgs/development/tools/build-managers/rebar3/default.nix`
## (3.28.1): `erlang` to build and run, `escript bootstrap`, `cp rebar3
## $out/bin`. Its OTP 29 edit of `rebar.config` only quiets warnings its
## `rebar3 ct` check phase fails on; this recipe runs no test suite, so it
## is not applied. nixpkgs' `rebar3WithPlugins` (plugin-aware wrapper) is a
## separate attribute with no counterpart here. Spack has no rebar3 package.

import repro_project_dsl
# Provisioning metadata for the `nativeBuildDeps:` names below: the
# standard library's `erlang` (nixpkgs on Nix hosts; this catalog's erlang
# recipe in path mode) and its system tools.
import repro_dsl_stdlib/packages/erlang
import repro_dsl_stdlib/packages/system_tools

const
  Rebar3Version* = "3.28.1"
  Rebar3Commit* = "bb0f19329970e3d37cdd3b7e799a45a7c36973be"
  Rebar3GitUrl* = "https://github.com/erlang/rebar3.git"
  Rebar3ArchiveSha256* =
    "601a7c3a9479d25708c45ae270f6d4e824e5110db2d1ad7cc1a7b7913cd69b93"

  Rebar3BootstrapCommand* =
    "export HOME=\"$(mktemp -d)\" REBAR_OFFLINE=1 LANG=C.UTF-8 && " &
    "escript bootstrap"
  Rebar3InstallCommand* =
    "mkdir -p $out/bin && cp rebar3 $out/bin/rebar3 && " &
    "chmod 0755 $out/bin/rebar3"
  Rebar3SmokeCommand* = "rebar3 version"

package rebar3Source:
  versions:
    "3.28.1":
      sourceRevision = Rebar3Version
      sourceUrl = Rebar3GitUrl
      sourceRepository = Rebar3GitUrl

  fetch:
    gitUrl: Rebar3GitUrl
    gitRevision: Rebar3Commit
    sha256: Rebar3ArchiveSha256
    # `git archive` writes no top-level directory.
    extractStrip: 0

  nativeBuildDeps:
    # `escript` and the OTP applications the bootstrap compiles against.
    "erlang >=27"
    # The git fetch and archive extraction.
    "git"
    "sh"
    "rm"
    "mkdir"
    "mv"
    "sha256sum"
    "tar"
    # The build and install steps.
    "mktemp"
    "cp"
    "chmod"

  runtimeDeps:
    # The installed escript's `#!/usr/bin/env escript`.
    "erlang >=27"

  executable rebar3:
    build:
      shell Rebar3BootstrapCommand
      shell Rebar3InstallCommand
