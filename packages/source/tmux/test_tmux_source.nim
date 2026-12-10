## The `tmux` from-source recipe.
##
## What these cases guard: the pinned release archive, that the recipe
## realizes the same command the standard library's `tmux` package
## publishes, the flags that keep the binary independent of the build
## host's terminfo, and the `sixel` option's default and renderings.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
# The canonical `tmux` package this recipe realizes from source.
import repro_dsl_stdlib/packages/tmux as tmuxInterface

import ./repro

suite "tmuxSource dependency contract":
  test "pins the upstream 3.8a release source distribution":
    let versions = registeredVersions("tmuxSource")
    check versions.len == 1
    check versions[0].version == TmuxVersion
    check versions[0].sourceRevision == "3.8a"
    check versions[0].sourceUrl == TmuxSourceUrl
    check versions[0].sourceRepository == "https://github.com/tmux/tmux.git"

    let fetch = registeredFetchSpec("tmuxSource")
    check fetch.kind == dfkTarball
    check fetch.url == TmuxSourceUrl
    check fetch.url.endsWith("/3.8a/tmux-3.8a.tar.gz")
    check fetch.hashAlg == dshaSha256
    check fetch.hashHex == TmuxSourceSha256
    check fetch.extractStrip == 1

  test "exports the tmux command":
    let artifacts = registeredArtifacts("tmuxSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "tmux"
    check artifacts[0].kind == dakExecutable

  test "publishes the command the standard library's tmux package names":
    # Selecting this realization instead of the Nix or MSYS2 one must leave
    # a consumer's `repro.nim` unchanged, so both name the same command.
    let canonical = registeredPackages().filterIt(it.packageName == "tmux")
    require canonical.len == 1
    var commands: seq[string]
    for slice in canonical[0].nixProvisioning:
      commands.add(slice.executablePath.extractFilename.changeFileExt(""))
    for slice in canonical[0].tarballProvisioning:
      commands.add(slice.executablePath.extractFilename.changeFileExt(""))
    check commands.len > 0
    for command in commands:
      check command == registeredArtifacts("tmuxSource")[0].artifactName

  test "links the catalog's libevent and ncurses":
    for dep in ["libevent", "ncurses"]:
      check dep in registeredBuildDeps("tmuxSource")
      check dep in registeredRuntimeDeps("tmuxSource")

  test "configure tools are build-machine dependencies only":
    let authored = registeredAuthoredNativeBuildDeps("tmuxSource")
    for tool in ["awk", "cmp", "diff", "sed", "grep", "pkg-config"]:
      check tool in authored
      check tool notin registeredBuildDeps("tmuxSource")
      check tool notin registeredRuntimeDeps("tmuxSource")
    let nativeDeps = registeredNativeBuildDeps("tmuxSource")
    for tool in ["gcc", "make", "sh", "curl", "sha256sum", "tar", "gzip",
                 "cp", "patchelf"]:
      check nativeDeps.anyIt(it.startsWith(tool))

  test "needs neither a parser generator nor an autotools regeneration":
    # The release tarball carries `configure` and `cmd-parse.c`. A `bison`
    # or `autoconf` here would mean the recipe had moved to the git tag.
    let nativeDeps = registeredNativeBuildDeps("tmuxSource")
    for absent in ["bison", "byacc", "yacc", "autoconf", "automake",
                   "autoreconf", "libtool"]:
      check not nativeDeps.anyIt(it.startsWith(absent))
    check "ac_cv_prog_found_yacc=yes" in tmuxConfigureOptions()

  test "keeps dependency tracking, which creates compat/ out of tree":
    # Only the dependency-tracking setup in config.status creates the
    # directory the `LIBOBJS` replacement objects are compiled into.
    for sixel in [false, true]:
      check "--disable-dependency-tracking" notin
        tmuxConfigureOptions(sixel = sixel)

  test "make install may write the man page it generates into the source":
    # Upstream's install hook writes `tmux.1.mdoc` into `$(srcdir)`.
    var installActions = 0
    for action in registeredBuildActions():
      if action.id.startsWith("autotools-make-install-tmuxSource-"):
        inc installActions
        check action.readOnlyRoots.len == 0
    check installActions == 1

  test "the default TERM does not depend on the build host's terminfo":
    # Without `--with-TERM`, configure runs `setupterm` probes against
    # whatever terminfo database the build machine has.
    check "--with-TERM=tmux-256color" in tmuxConfigureOptions()

  test "links terminfo from libtinfow and nothing else from ncurses":
    let options = tmuxConfigureOptions()
    check "LIBTINFOW_LIBS=-ltinfow" in options
    # pkg.m4 only takes the override when both halves are non-empty.
    check options.anyIt(it.startsWith("LIBTINFOW_CFLAGS=") and
      it.len > "LIBTINFOW_CFLAGS=".len)
    check not options.anyIt(it.contains("-lncurses"))

suite "tmuxSource sixel option":
  test "is registered and off by default, as upstream ships it":
    check TmuxSixelConfigKey in registeredConfigKeys()
    check not readConfigurable[bool](TmuxSixelConfigKey)
    check not tmuxSixelRequested()

  test "the default rendering does not enable sixel":
    let options = tmuxConfigureOptions()
    check options == tmuxConfigureOptions(sixel = false)
    check not options.anyIt(it.contains("sixel"))

  test "turning it on appends --enable-sixel and changes nothing else":
    let options = tmuxConfigureOptions(sixel = true)
    check options[^1] == "--enable-sixel"
    check options[0 ..< options.len - 1] == tmuxConfigureOptions()
