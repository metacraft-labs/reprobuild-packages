## lua-language-server -- LuaLS, the Lua language server.
##
## The canonical identity of the package, with the realizations a Linux
## x86_64 desktop can use today: the pinned nixpkgs' `lua-language-server`,
## and upstream's own release archive for 3.19.2.
## `packages/source/lua-language-server` builds the same release from its
## submodules source archive.
##
## The Linux x86_64 archive is `lua-language-server-3.19.2-linux-x64.tar.gz`.
## It holds the whole server tree at its root -- `bin/lua-language-server`
## beside `bin/main.lua`, and the `main.lua`, `script/`, `meta/` and
## `locale/` it loads relative to the executable -- so nothing is stripped
## and the executable is `bin/lua-language-server`. The server writes its
## log and generated metadata under its own tree unless it is given
## `--logpath` and `--metapath`; an editor that starts it from a read-only
## store should pass both (the source recipe's launcher does). Its SHA-256
## was computed over the archive downloaded from the GitHub release
## (2026-12-10); upstream publishes no checksum file. Other platforms are
## not pinned yet.
##
## The arm declares its `version`, because the engine offers an arm
## without one to unranged uses only.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  LuaLanguageServerVersion = "3.19.2"
  LuaLanguageServerBase =
    "https://github.com/LuaLS/lua-language-server/releases/download/" &
    LuaLanguageServerVersion & "/lua-language-server-" &
    LuaLanguageServerVersion & "-"

package `lua-language-server`:
  provisioning:
    nixPackage "nixpkgs#lua-language-server",
      executablePath = "bin/lua-language-server",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = LuaLanguageServerBase & "linux-x64.tar.gz",
      sha256 = "93ad326b10f6c00911dd8c450fa098332dbd8f9f45d1052f5636a2d54479b947",
      archiveType = "tar.gz",
      executablePath = "bin/lua-language-server",
      packageId = "lua-language-server@" & LuaLanguageServerVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:lua-language-server@" &
        LuaLanguageServerVersion &
        ":linux-x86_64:sha256:93ad326b10f6c00911dd8c450fa098332dbd8f9f45d1052f5636a2d54479b947",
      version = LuaLanguageServerVersion
