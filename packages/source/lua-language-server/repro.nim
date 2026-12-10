## `lua-language-server` from source.
##
## LuaLS, the Lua language server, built the way upstream's `make.sh` does:
## its bundled `luamake` is bootstrapped with ninja, then `luamake` builds
## the server. It serves the Lua buffers of the editors in this catalog
## (neovim, helix, zed) beside `stylua`.
##
## ## What the version pins
##
## 3.19.2, the latest upstream release, the same version the
## `packages/interfaces/lua-language-server` release archive carries. The
## source is upstream's `lua-language-server-3.19.2-submodules.zip`
## release asset, which carries every git submodule (bee.lua, luamake,
## EmmyLuaCodeStyle, lpeglabel and the API metadata); a `git archive` of the
## tag would leave them out. Upstream publishes no checksum for it: the
## SHA-256 is over the bytes downloaded from the GitHub release
## (2026-12-10).
##
## ## How it builds
##
## The archive is a zip, so the fetch keeps it whole (`dataFile`) and the
## first step unpacks it with Python's `zipfile`, as the python-msgspec
## recipe does. It is unpacked into a work tree under `$out`, never into
## `$extracted`: luamake writes its `build/` directory and the finished
## `bin/` into the source tree it runs in, and the fetched tree is read
## only. Then, as `make.sh` and Nixpkgs do:
##
## 1. `ninja -f compile/ninja/linux.ninja` in `3rd/luamake` builds luamake
##    (gcc and `ar`, through the committed ninja file);
## 2. `luamake rebuild` in the tree root builds `bin/lua-language-server`
##    and `bin/main.lua`, then runs bee.lua's and the server's own tests
##    unless the option below turns them off.
##
## The install follows Nixpkgs' layout: the server and the Lua sources it
## loads (`main.lua`, `debugger.lua`, `script/`, `meta/`, `locale/`, and
## `changelog.md`, which `--version` reads) under
## `share/lua-language-server`, and a `bin/lua-language-server` launcher
## that points `--logpath` and `--metapath` at
## `${XDG_CACHE_HOME:-$HOME/.cache}/lua-language-server`, because their
## default is inside the install tree, which is not writable.
##
## ## Prior art and options
##
## Nixpkgs (`pkgs/by-name/lu/lua-language-server/package.nix`) builds the
## same tag the same way and runs the tests, after deleting two that fail
## for reasons unrelated to the package (bee.lua's file-watch test, flaky
## on darwin, and `tclient.tests.load-relative-library`, flaky on Linux,
## LuaLS issue 2926). The same two are deleted here, in the work tree.
## Nixpkgs also links nixpkgs' `fmt` instead of the copy bee.lua bundles,
## and lists `libbfd` and `libunwind`; this recipe keeps the bundled `fmt`
## (no catalog package is needed for it) and needs neither of the others,
## because bee.lua's Linux build has both links commented out at this
## release. `-d:luaLanguageServerTests=false` builds without the tests,
## which is luamake's `notest` switch; the default (on) is Nixpkgs'. Spack
## has no LuaLS package.
##
## ## Verification
##
## Not built with `repro` (no V2 run): the engine at this catalog's pin
## could not complete a build in the sandbox it was tried in. Built by hand
## instead (2026-12-10):
## the steps above, run by hand on this archive (gcc 15, ninja,
## 1m25s on 4 vCPU, upstream's tests included and passing), produced a tree
## whose launcher reported `3.19.2` and answered an LSP `initialize` over
## stdio with the install tree read-only.
## The contract test beside this file checks the pins, not a build.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LuaLanguageServerVersion* = "3.19.2"
  LuaLanguageServerSourceUrl* =
    "https://github.com/LuaLS/lua-language-server/releases/download/" &
    LuaLanguageServerVersion & "/lua-language-server-" &
    LuaLanguageServerVersion & "-submodules.zip"
  LuaLanguageServerSourceSha256* =
    "819ecf3bba08c1e6ea182c78d0236990004d47651cc5165aaafc879cb0d71444"
  luaLanguageServerTests* {.booldefine.} = true

  # The tree luamake builds in, under the package's output root.
  WorkTree = "$out/work"
  ShareDir = "$out/share/lua-language-server"

proc luamakeRebuildCommand*(): string =
  ## The `luamake rebuild` line, with `notest` when the tests are off.
  result = "./3rd/luamake/luamake rebuild"
  if not luaLanguageServerTests:
    result.add(" --notest")

proc launcherScript*(): string =
  ## The `bin/lua-language-server` launcher. Written with single-quoted
  ## `printf` so the shell expansions stay in the file and run when the
  ## launcher does.
  result = "#!/bin/sh\n" &
    "prefix=$(CDPATH= cd -- \"$(dirname -- \"$0\")/..\" && pwd)\n" &
    "cache=\"${XDG_CACHE_HOME:-$HOME/.cache}/lua-language-server\"\n" &
    "exec \"$prefix/share/lua-language-server/bin/lua-language-server\" " &
    "--logpath=\"$cache/log\" --metapath=\"$cache/meta\" \"$@\"\n"

package luaLanguageServerSource:
  versions:
    "3.19.2":
      sourceRevision = LuaLanguageServerVersion
      sourceUrl = LuaLanguageServerSourceUrl
      sourceRepository = "https://github.com/LuaLS/lua-language-server.git"

  fetch:
    url: LuaLanguageServerSourceUrl
    sha256: LuaLanguageServerSourceSha256
    dataFile: true

  nativeBuildDeps:
    # Unpacks the source zip.
    "python3 >=3.8"
    # Runs luamake's committed bootstrap ninja file; luamake then drives
    # ninja itself for the server.
    "ninja >=1.7"
    # The C and C++ compiler both ninja files name (`cc = gcc`), and `ar`
    # for luamake's static libraries.
    "gcc >=11"
    "binutils"

  config:
    discard

  executable `lua-language-server`:
    build:
      shell "rm -rf " & WorkTree & " " & ShareDir & " && mkdir -p " &
        WorkTree & " && python3 -m zipfile -e $extracted/source " & WorkTree
      # Nixpkgs' two test deletions (see the header).
      shell "cd " & WorkTree & " && sed -i '/require \"test_filewatch\"/d' " &
        "3rd/bee.lua/test/test.lua && sed -i " &
        "\"/require 'tclient.tests.load-relative-library'/d\" " &
        "test/tclient/init.lua"
      shell "cd " & WorkTree & "/3rd/luamake && ninja -f compile/ninja/linux.ninja"
      shell "cd " & WorkTree & " && " & luamakeRebuildCommand()
      shell "mkdir -p " & ShareDir & "/bin $out/bin && cd " & WorkTree &
        " && install -m755 bin/lua-language-server " & ShareDir & "/bin/ && " &
        "install -m644 bin/main.lua " & ShareDir & "/bin/ && " &
        "install -m644 main.lua debugger.lua changelog.md " & ShareDir &
        "/ && cp -r locale meta script " & ShareDir & "/"
      shell "printf '%s' '" & launcherScript() & "' > $out/bin/lua-language-server" &
        " && chmod +x $out/bin/lua-language-server"
      shell "rm -rf " & WorkTree

  runtimeDeps:
    discard
