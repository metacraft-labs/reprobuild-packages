## The `lua-language-server` from-source recipe.
##
## Pins the submodules zip, the build closure upstream's `make.sh` needs,
## Nixpkgs' test default and the launcher's writable paths.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import ./repro

suite "lua-language-server source recipe":
  test "fetches the release's submodules zip whole":
    let spec = registeredFetchSpec("luaLanguageServerSource")
    check spec.kind == dfkDataFile
    check spec.url == "https://github.com/LuaLS/lua-language-server/" &
      "releases/download/3.19.2/lua-language-server-3.19.2-submodules.zip"
    check spec.hashHex ==
      "819ecf3bba08c1e6ea182c78d0236990004d47651cc5165aaafc879cb0d71444"

  test "publishes the single lua-language-server command":
    let artifacts = registeredArtifacts("luaLanguageServerSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "lua-language-server"
    check artifacts[0].kind == dakExecutable

  test "realizes the version the release-archive interface carries":
    check LuaLanguageServerVersion == "3.19.2"

  test "declares what make.sh runs and nothing Nixpkgs adds":
    let deps = registeredNativeBuildDeps("luaLanguageServerSource")
    check deps.anyIt(it.startsWith("ninja"))
    check deps.anyIt(it.startsWith("gcc"))
    check deps.anyIt(it.startsWith("binutils"))
    check deps.anyIt(it.startsWith("python3"))
    # bee.lua's Linux build has its bfd and unwind links commented out,
    # and the bundled fmt is used.
    for absent in ["fmt", "libbfd", "libunwind", "cmake", "lua"]:
      check not deps.anyIt(it == absent or it.startsWith(absent & " "))

  test "runs upstream's tests by default, as Nixpkgs does":
    check luaLanguageServerTests
    check luamakeRebuildCommand() == "./3rd/luamake/luamake rebuild"

  test "the launcher keeps logs and metadata out of the install tree":
    let script = launcherScript()
    check script.startsWith("#!/bin/sh\n")
    check "--logpath=\"$cache/log\"" in script
    check "--metapath=\"$cache/meta\"" in script
    check "${XDG_CACHE_HOME:-$HOME/.cache}/lua-language-server" in script
    check "share/lua-language-server/bin/lua-language-server" in script
    # The recipe writes it inside single quotes, and the custom-shell
    # convention rewrites these placeholders in every command.
    check '\'' notin script
    for token in ["$out", "$extracted", "$fetch"]:
      check token notin script
