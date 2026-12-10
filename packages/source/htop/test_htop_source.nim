## The `htop` from-source recipe.
##
## What these cases guard: the pinned release archive and its published
## digest, that every library-dependent feature configure would otherwise
## auto-detect is pinned, and the `unicode` and `debug` options' defaults
## and renderings.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

suite "htopSource dependency contract":
  test "pins the upstream 3.5.3 release source distribution":
    let versions = registeredVersions("htopSource")
    check versions.len == 1
    check versions[0].version == HtopVersion
    check versions[0].sourceRevision == "3.5.3"
    check versions[0].sourceUrl == HtopSourceUrl
    check versions[0].sourceRepository ==
      "https://github.com/htop-dev/htop.git"

    let fetch = registeredFetchSpec("htopSource")
    check fetch.kind == dfkTarball
    check fetch.url == HtopSourceUrl
    check fetch.url.endsWith("/3.5.3/htop-3.5.3.tar.xz")
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex == HtopSourceSha256
    check fetch.extractStrip == 1

  test "exports the htop command":
    let artifacts = registeredArtifacts("htopSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "htop"
    check artifacts[0].kind == dakExecutable

  test "links the catalog's ncurses and no other library":
    check registeredBuildDeps("htopSource") == @["ncurses"]
    check registeredRuntimeDeps("htopSource") == @["ncurses"]

  test "configure tools are build-machine dependencies only":
    let authored = registeredAuthoredNativeBuildDeps("htopSource")
    for tool in ["awk", "cmp", "diff", "sed", "grep"]:
      check tool in authored
      check tool notin registeredBuildDeps("htopSource")
      check tool notin registeredRuntimeDeps("htopSource")
    let nativeDeps = registeredNativeBuildDeps("htopSource")
    for tool in ["gcc", "make", "sh", "curl", "sha256sum", "tar", "xz",
                 "cp", "patchelf"]:
      check nativeDeps.anyIt(it.startsWith(tool))
    for absent in ["autoconf", "automake", "autoreconf", "libtool"]:
      check not nativeDeps.anyIt(it.startsWith(absent))

  test "pins every feature configure would auto-detect from the host":
    # Each of these defaults to "check": on if the build machine has the
    # library. None of those libraries is a declared dependency.
    let options = htopConfigureOptions()
    for flag in ["--disable-hwloc", "--disable-capabilities",
                 "--disable-delayacct", "--disable-sensors",
                 "--disable-demangling", "--without-libunwind"]:
      check flag in options

  test "names its curses libraries instead of asking pkg-config":
    let options = htopConfigureOptions()
    check "CURSES_CFLAGS=" in options
    check "CURSES_LIBS='-lncursesw -ltinfow'" in options

suite "htopSource options":
  test "both are registered with Spack's defaults":
    check HtopUnicodeConfigKey in registeredConfigKeys()
    check HtopDebugConfigKey in registeredConfigKeys()
    check readConfigurable[bool](HtopUnicodeConfigKey)
    check not readConfigurable[bool](HtopDebugConfigKey)
    check htopUnicodeRequested()
    check not htopDebugRequested()

  test "the default rendering enables unicode and disables debug":
    let options = htopConfigureOptions()
    check options == htopConfigureOptions(unicode = true, debug = false)
    check "--enable-unicode" in options
    check "--disable-debug" in options
    check "--disable-unicode" notin options
    check "--enable-debug" notin options

  test "each option flips only its own flag":
    let default = htopConfigureOptions()
    let narrow = htopConfigureOptions(unicode = false)
    let debug = htopConfigureOptions(debug = true)
    check narrow.len == default.len
    check debug.len == default.len
    for i in 0 ..< default.len:
      if default[i] == "--enable-unicode":
        check narrow[i] == "--disable-unicode"
        check debug[i] == default[i]
      elif default[i] == "--disable-debug":
        check debug[i] == "--enable-debug"
        check narrow[i] == default[i]
      else:
        check narrow[i] == default[i]
        check debug[i] == default[i]
