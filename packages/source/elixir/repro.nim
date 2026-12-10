## `elixir` built from the upstream 1.20.5 release source.
##
## A from-source realization of the `elixir` package that reprobuild's
## standard library defines (`repro_dsl_stdlib/packages/elixir.nim`), not a
## second package. Elixir 1.20 needs Erlang/OTP 27 to 29; it is built with,
## and runs on, the `erlang` package (this catalog's recipe builds OTP 29.2).
##
## ## Source and digest
##
## Upstream publishes no source tarball and no source checksum: its release
## assets are BEAM bytecode builds (`elixir-otp-<N>.zip`), the Windows
## installers and the docs. So the source is the v1.20.5 tag (commit
## `4a28692668bef879029291b7ff329a84a1f933bb`, 2026-10-29), fetched by
## commit and packed with `git archive`. The SHA-256 below is of that
## archive, computed from a clone made on 2026-12-10 with the same `git
## archive --format=tar HEAD` the fetch runs. The tree it holds hashes to
## the source hash nixpkgs pins for the tag
## (`sha256-MsRNaWAQ05ysL3hOqpfhm//tRNL0Z4Ia/NfEWEQfEWE=`).
##
## Not built: it needs an Erlang/OTP on `PATH`, and the erlang recipe was
## not built either. The smoke run is `ElixirSmokeCommand`.
##
## ## Build
##
## Elixir has no configure step: `make` compiles, `make install PREFIX=/usr`
## installs under `DESTDIR`. The build needs only `erl`, `erlc` and
## `escript`. Its environment follows nixpkgs' `generic-builder.nix`:
## `LANG=C.UTF-8`, and `ERL_COMPILER_OPTIONS` with `deterministic`. Two
## additions keep the result independent of the build host:
## `SOURCE_DATE_EPOCH` (the release commit's time, which `System.build_info`
## records instead of the build's wall clock) and a `GIT_DIR` that does not
## exist (Elixir records `git rev-parse HEAD` of whatever repository the
## build tree sits in, here this catalog's checkout).
##
## `lib/elixir/scripts/generate_app.escript` is run directly and starts with
## `#!/usr/bin/env escript`; its first line is pointed at the `escript` on
## the build's `PATH`, as nixpkgs' `patchShebangs` does.
##
## ## Prior art
##
## nixpkgs `pkgs/development/interpreters/elixir/` (1.20.nix, 1.20.5,
## OTP 27 to 29). Spack has no elixir package. nixpkgs' `postFixup` wraps
## each command with a `PATH` holding erlang, coreutils, curl and bash; here
## `erlang` is a `runtimeDeps:` entry instead, and the launchers need nothing
## else beyond `sh`. Its `postInstall` copy of the `lib/*/lib` sources (for
## language servers) is not done.
##
## Options mirrored from nixpkgs: `debugInfo` (the builder's `debugInfo`,
## which nixpkgs' BEAM package set passes as `true` for every Elixir) adds
## `debug_info` to `ERL_COMPILER_OPTIONS`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result
# Provisioning metadata for `nativeBuildDeps: "erlang"` and
# `"install-file"` (coreutils' `install`).
import repro_dsl_stdlib/packages/erlang
import repro_dsl_stdlib/packages/coreutils_install

const
  ElixirVersion* = "1.20.5"
  ElixirCommit* = "4a28692668bef879029291b7ff329a84a1f933bb"
  ElixirGitUrl* = "https://github.com/elixir-lang/elixir.git"
  ElixirArchiveSha256* =
    "4f66bce1a04e17c9a9fb4cbe734980992982cbdc79b03d97d8c91e503b58d15b"
  ElixirSourceDateEpoch* = "1793301890"
    ## The v1.20.5 commit's committer time, 2026-10-29T20:24:50+01:00.

  ElixirDebugInfoConfigKey* = "package.elixirSource.debugInfo"

  ElixirCommands* = ["elixir", "elixirc", "iex", "mix"]

  ElixirShebangPatch* =
    "sed -i \"1s|^#!/usr/bin/env escript\\$|#!$(command -v escript)|\" " &
    "src/lib/elixir/scripts/generate_app.escript"

  ElixirSmokeCommand* =
    "elixir -e 'IO.puts(System.version())'"
    ## The V2 smoke run: prints `1.20.5`.

  ## `make install` links `<prefix>/bin/<cmd>` to `../lib/elixir/bin/<cmd>`.
  ## The launcher scripts find their library through `readlink` on `$0`,
  ## which works through that link but not from the dereferenced copy the
  ## build stages at `.repro/output/<cmd>/<cmd>`. Each link is replaced with
  ## a script that execs the real launcher from beside its own resolved
  ## location, or from the install mirror beside the staged copy.
  ElixirBinWrapperCommand* = """cd "$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin" && for f in *; do [ -L "$f" ] || continue; t=$(readlink "$f"); case "$t" in ../lib/elixir/*) ;; *) continue ;; esac; rel=${t#../}; rm -f "$f"; printf '#!/bin/sh\nhere=$(dirname "$(readlink -f "$0")")\nfor root in "$here/.." "$here/../install/usr"; do\n  [ -x "$root/%s" ] && exec "$root/%s" "$@"\ndone\necho "%s: no lib/elixir beside $0" >&2\nexit 127\n' "$rel" "$rel" "$f" > "$f"; chmod 0755 "$f"; done"""

proc elixirCompilerOptions*(debugInfo: bool = true): string =
  ## `ERL_COMPILER_OPTIONS`, as nixpkgs sets it.
  if debugInfo: "[deterministic,debug_info]" else: "[deterministic]"

proc elixirDebugInfoRequested*(): bool =
  readConfigurable[bool](ElixirDebugInfoConfigKey)

proc elixirBuildEnv*(debugInfo: bool = true): seq[(string, string)] =
  @[
    ("LANG", "C.UTF-8"),
    ("ERL_COMPILER_OPTIONS", elixirCompilerOptions(debugInfo)),
    ("SOURCE_DATE_EPOCH", ElixirSourceDateEpoch),
    ("GIT_DIR", "/nonexistent"),
  ]

package elixirSource:
  versions:
    "1.20.5":
      sourceRevision = "v" & ElixirVersion
      sourceUrl = ElixirGitUrl
      sourceRepository = ElixirGitUrl

  fetch:
    gitUrl: ElixirGitUrl
    gitRevision: ElixirCommit
    sha256: ElixirArchiveSha256
    # `git archive` writes no top-level directory.
    extractStrip: 0

  nativeBuildDeps:
    # `erl`, `erlc` and `escript`; Elixir 1.20 refuses OTP older than 27.
    "erlang >=27"
    "make >=4"
    # The git fetch and archive extraction.
    "git"
    "sh"
    "rm"
    "mkdir"
    "mv"
    "sha256sum"
    "tar"
    # The Makefile's install (`install -m`), man-page and version-check
    # steps.
    "install-file"
    "sed"
    "grep"
    "cp"
    "ln"
    "chmod"
    # `ElixirBinWrapperCommand`.
    "readlink"
    "dirname"

  config:
    ## Compile Elixir's Erlang modules with debug info (nixpkgs
    ## `debugInfo`, `true` in its BEAM package set).
    debugInfo: bool = true

  executable elixir:
    discard

  executable elixirc:
    discard

  executable iex:
    discard

  executable mix:
    discard

  build:
    setCurrentOwningPackageOverride("elixirSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        # Make variables for both the compile and the install.
        configureOptions = @["PREFIX=/usr"],
        srcPatches = @[ElixirShebangPatch],
        postInstallCommands = @[ElixirBinWrapperCommand],
        extraEnv = elixirBuildEnv(elixirDebugInfoRequested()),
        configureOutputFiles = @[])
      for command in ElixirCommands:
        discard pkg.executable(command)
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    # The launchers exec `erl` from `PATH`; `mix` starts with
    # `#!/usr/bin/env elixir`.
    "erlang >=27"
