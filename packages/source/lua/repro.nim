## `lua` from source: the Lua 5.4 interpreter, compiler and C library
## (lua.org).
##
## Lua is a small embeddable scripting language. The release tarball ships
## a plain Makefile and no configure step; `make` builds the static C
## library `liblua.a`, the stand-alone interpreter `lua` and the bytecode
## compiler `luac`, and `make install` copies them, the five public headers
## and two man pages under `INSTALL_TOP`.
##
## ## What the version pins
##
## 5.4.8, the release NetHack 5.0.0 is written against: its build pins
## `LUA_VERSION = 5.4.8`, and its Lua sandbox refuses at startup any 5.4
## release other than 5.4.8 (and any 5.5 release other than 5.5.0). Lua
## 5.4.9 and 5.5.1 are newer; this recipe exists for NetHack, so it stays on
## the release NetHack accepts. NetHack is not in the catalog yet, and `lua`
## has no other consumer.
##
## ## Where the digest comes from
##
## lua.org publishes the SHA-256 of every release on its download page
## (`https://www.lua.org/ftp/`); the pin is that published value, and the
## tarball downloaded here on 2026-12-10 hashes to it. Spack pins the same
## digest for 5.4.8. Not built (V2) in the cloud sandbox when this recipe
## was written; see the commit that adds it for its build status.
##
## ## How it is built
##
## `make PLAT=linux MYCFLAGS=-fPIC`: the `linux` target is upstream's
## Linux build without readline (`-DLUA_USE_LINUX`, `-Wl,-E -ldl`), and
## `MYCFLAGS` is the Makefile's hook for extra compiler flags, so position-
## independent objects let `liblua.a` be linked into shared objects too.
## `make install` takes `INSTALL_TOP` under the staging root, and the man
## pages go to `share/man/man1` rather than upstream's `man/man1`. Before
## the build, `LUA_ROOT` in `luaconf.h` (the root of the default module
## search paths) moves from `/usr/local/` to the `/usr` prefix.
##
## ## Prior art
##
## nixpkgs (`pkgs/development/interpreters/lua-5`, `lua5_4`, at 5.4.9)
## builds with `-fPIC`, rewrites `LUA_ROOT` to its prefix and installs the
## man pages under `share/man/man1`, as here. Spack
## (`repos/spack_repo/builtin/packages/lua`) builds the same `linux` target
## with a PIC flag and `INSTALL_TOP=<prefix>`. Where this recipe differs:
##
## * Both link the interpreter against readline (and ncurses). The `linux`
##   target here leaves readline out: the recipe exists to give NetHack its
##   Lua library, and readline would only add line editing to the
##   interactive `lua` prompt at the cost of two more dependencies.
## * Both also build a shared `liblua.so` (nixpkgs appends a DSO rule to
##   the Makefile; Spack's `shared` variant, on by default, converts the
##   static archive). Upstream's Makefile builds the static archive only,
##   which is what NetHack links, so neither the shared library nor an
##   option for it is mirrored. nixpkgs' `lua.pc` is not written either.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LuaVersion* = "5.4.8"
  LuaSourceUrl* = "https://www.lua.org/ftp/lua-5.4.8.tar.gz"
  LuaSourceSha256* =
    "4f18ddae154e793e46eeab727c59ef1c0c0c2b744e7b94219710d76f530629ae"
  LuaMakeVars* = [
    "PLAT=linux",
    "MYCFLAGS=-fPIC",
  ]
  LuaInstallMakeVars* = [
    # The Makefile has no DESTDIR; `make` expands the staging root that
    # the install step passes as `DESTDIR`.
    "INSTALL_TOP=$(DESTDIR)/usr",
    "INSTALL_MAN=$(DESTDIR)/usr/share/man/man1",
  ]
  LuaRootPatch* =
    "sed -i 's|^#define LUA_ROOT\t\"/usr/local/\"|#define LUA_ROOT\t\"/usr/\"|' " &
    "./src/src/luaconf.h; grep -q '^#define LUA_ROOT\t\"/usr/\"' " &
    "./src/src/luaconf.h"

package luaSource:
  versions:
    "5.4.8":
      sourceRevision = "v" & LuaVersion
      sourceUrl = LuaSourceUrl
      sourceRepository = "https://github.com/lua/lua"

  fetch:
    url: LuaSourceUrl
    sha256: LuaSourceSha256
    # The tarball wraps its tree in one `lua-5.4.8/` directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    # The `LUA_ROOT` edit before the build.
    "sed"
    "grep"
    # What upstream's `install` target runs; coreutils' `install` is the
    # `install-file` identity.
    "mkdir"
    "install-file"

  config:
    discard

  executable lua:
    discard

  executable luac:
    discard

  library libLua:
    discard

  build:
    setCurrentOwningPackageOverride("luaSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        # No configure step: these become `make` command-line variables.
        configureOptions = @LuaMakeVars,
        installMakeVars = @LuaInstallMakeVars,
        skipConfigure = true,
        srcPatches = @[LuaRootPatch],
      )
      discard pkg.executable("lua")
      discard pkg.executable("luac")
      discard pkg.library("libLua")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
