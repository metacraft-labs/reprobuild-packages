## The `rebar3` from-source recipe.
##
## What these cases guard: the source is the 3.28.1 commit itself (upstream
## publishes no source tarball), the bootstrap stays offline and builds
## from the tree's vendored dependencies, and the result is the escript
## the erlang package runs.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "rebar3Source dependency contract":
  test "pins the 3.28.1 commit as a git archive":
    let versions = registeredVersions("rebar3Source")
    check versions.len == 1
    check versions[0].version == "3.28.1"
    check versions[0].sourceRevision == "3.28.1"
    check versions[0].sourceRepository == "https://github.com/erlang/rebar3.git"

    let fetch = registeredFetchSpec("rebar3Source")
    check fetch.kind == dfkGitArchive
    check fetch.url == "https://github.com/erlang/rebar3.git"
    # A commit id, not the tag: a moved tag cannot change what is built.
    check fetch.gitRevision == "bb0f19329970e3d37cdd3b7e799a45a7c36973be"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "601a7c3a9479d25708c45ae270f6d4e824e5110db2d1ad7cc1a7b7913cd69b93"
    check fetch.extractStrip == 0

  test "exports the rebar3 escript":
    let artifacts = registeredArtifacts("rebar3Source")
    check artifacts.len == 1
    check artifacts[0].artifactName == "rebar3"
    check artifacts[0].kind == dakExecutable

  test "builds and runs with Erlang/OTP 27 or newer":
    let nativeDeps = registeredNativeBuildDeps("rebar3Source")
    check "erlang >=27" in nativeDeps
    check "erlang >=27" in registeredRuntimeDeps("rebar3Source")
    for tool in ["git", "sh", "sha256sum", "tar", "mktemp", "cp"]:
      check nativeDeps.anyIt(it.startsWith(tool))

  test "the bootstrap is offline and reads no user configuration":
    check "escript bootstrap" in Rebar3BootstrapCommand
    check "REBAR_OFFLINE=1" in Rebar3BootstrapCommand
    check "HOME=\"$(mktemp -d)\"" in Rebar3BootstrapCommand
    # Every dependency comes from `vendor/`: no earlier rebar3 and no hex
    # client takes part in the build.
    let deps = registeredNativeBuildDeps("rebar3Source")
    check not deps.anyIt(it.startsWith("rebar3"))
    check not deps.anyIt(it.startsWith("hex"))

  test "installs the escript the bootstrap wrote":
    check Rebar3InstallCommand.contains("cp rebar3 $out/bin/rebar3")
