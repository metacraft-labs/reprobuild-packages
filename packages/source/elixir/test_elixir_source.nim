## The `elixir` from-source recipe.
##
## What these cases guard: the source is the v1.20.5 commit itself
## (upstream publishes no source tarball), the build runs on the `erlang`
## package with nixpkgs' environment plus the two settings that keep the
## host out of the result, and the installed commands stay relocatable.

import std/[os, osproc, sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "elixirSource dependency contract":
  test "pins the v1.20.5 commit as a git archive":
    let versions = registeredVersions("elixirSource")
    check versions.len == 1
    check versions[0].version == "1.20.5"
    check versions[0].sourceRevision == "v1.20.5"
    check versions[0].sourceRepository ==
      "https://github.com/elixir-lang/elixir.git"

    let fetch = registeredFetchSpec("elixirSource")
    check fetch.kind == dfkGitArchive
    check fetch.url == "https://github.com/elixir-lang/elixir.git"
    check fetch.gitRevision == "4a28692668bef879029291b7ff329a84a1f933bb"
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex ==
      "4f66bce1a04e17c9a9fb4cbe734980992982cbdc79b03d97d8c91e503b58d15b"
    check fetch.extractStrip == 0

  test "exports the four commands":
    let names = registeredArtifacts("elixirSource").mapIt(it.artifactName)
    check names.len == 4
    for name in ["elixir", "elixirc", "iex", "mix"]:
      check name in names

  test "builds and runs on Erlang/OTP 27 or newer, with no C toolchain":
    let nativeDeps = registeredNativeBuildDeps("elixirSource")
    check "erlang >=27" in nativeDeps
    check "erlang >=27" in registeredRuntimeDeps("elixirSource")
    for tool in ["make", "git", "install-file", "sed", "grep", "readlink"]:
      check nativeDeps.anyIt(it.startsWith(tool))
    for absent in ["gcc", "clang", "rebar3"]:
      check not nativeDeps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("elixirSource").len == 0

suite "elixirSource build environment":
  test "follows nixpkgs: UTF-8 locale and deterministic compiles":
    let env = elixirBuildEnv()
    check ("LANG", "C.UTF-8") in env
    check ("ERL_COMPILER_OPTIONS", "[deterministic,debug_info]") in env

  test "keeps the build host's clock and repository out":
    let env = elixirBuildEnv()
    # The v1.20.5 commit's time, not the build's.
    check ("SOURCE_DATE_EPOCH", "1793301890") in env
    check ("GIT_DIR", "/nonexistent") in env

  test "debugInfo defaults on, as nixpkgs' BEAM set builds it":
    check elixirDebugInfoRequested()
    check elixirCompilerOptions(debugInfo = false) == "[deterministic]"
    check ("ERL_COMPILER_OPTIONS", "[deterministic]") in
      elixirBuildEnv(debugInfo = false)

  test "points generate_app.escript at the escript on PATH":
    let root = getTempDir() / "elixir-shebang-probe"
    removeDir(root)
    createDir(root / "src" / "lib" / "elixir" / "scripts")
    defer: removeDir(root)
    let script = root / "src" / "lib" / "elixir" / "scripts" /
      "generate_app.escript"
    writeFile(script, "#!/usr/bin/env escript\n%% body\n")
    let bin = root / "bin"
    createDir(bin)
    writeFile(bin / "escript", "#!/bin/sh\n")
    setFilePermissions(bin / "escript", {fpUserRead, fpUserWrite, fpUserExec})
    let run = execCmdEx("cd " & quoteShell(root) & " && PATH=" &
      quoteShell(bin) & ":$PATH sh -c " & quoteShell(ElixirShebangPatch))
    check run.exitCode == 0
    check readFile(script) == "#!" & bin / "escript" & "\n%% body\n"

suite "elixirSource bin wrappers":
  test "replace the install's links with relocatable scripts":
    let root = getTempDir() / "elixir-wrapper-probe"
    removeDir(root)
    let usr = root / "out" / "usr"
    createDir(usr / "bin")
    createDir(usr / "lib" / "elixir" / "bin")
    let real = usr / "lib" / "elixir" / "bin" / "iex"
    writeFile(real, "#!/bin/sh\necho iex \"$@\"\n")
    setFilePermissions(real, {fpUserRead, fpUserWrite, fpUserExec})
    createSymlink("../lib/elixir/bin/iex", usr / "bin" / "iex")
    defer: removeDir(root)

    let wrap = execCmdEx("REPRO_AUTOTOOLS_INSTALL_ROOT=" &
      quoteShell(root / "out") & " sh -c " &
      quoteShell(ElixirBinWrapperCommand))
    check wrap.exitCode == 0
    check not symlinkExists(usr / "bin" / "iex")
    let direct = execCmdEx(quoteShell(usr / "bin" / "iex") & " -v")
    check direct.output.strip == "iex -v"

    let staged = root / "stage"
    createDir(staged / "iex")
    moveDir(root / "out", staged / "install")
    copyFile(staged / "install" / "usr" / "bin" / "iex", staged / "iex" / "iex")
    setFilePermissions(staged / "iex" / "iex",
                       {fpUserRead, fpUserWrite, fpUserExec})
    let viaStage = execCmdEx(quoteShell(staged / "iex" / "iex"))
    check viaStage.output.strip == "iex"
