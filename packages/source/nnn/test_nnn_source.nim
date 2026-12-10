## The `nnn` from-source recipe: its pinned release tarball, its one library,
## and the `make` switches its options turn into.

import std/[strutils, unittest]

import repro_project_dsl
import ./repro

suite "nnn source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("nnnSource")
    check spec.url ==
      "https://github.com/jarun/nnn/releases/download/v5.3/nnn-v5.3.tar.gz"
    check spec.hashHex ==
      "c626d57d0aaa5effe04a7e8c24ec9000bc3aca012461b821ecd3c81f5131bb6d"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1
    let versions = registeredVersions("nnnSource")
    check versions.len == 1
    check versions[0].version == NnnVersion
    check versions[0].sourceRevision == "v5.3"

  test "build dependencies are exact":
    check registeredAuthoredNativeBuildDeps("nnnSource") == @[
      "make", "gcc >=11", "pkg-config",
    ]
    check registeredBuildDeps("nnnSource") == @["ncurses >=6.0"]
    check registeredRuntimeDeps("nnnSource") == @["ncurses >=6.0"]

  test "publishes the single command":
    let artifacts = registeredArtifacts("nnnSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "nnnSource"
    check artifacts[0].artifactName == "nnn"
    check artifacts[0].kind == dakExecutable

suite "nnn build options":
  test "the default build is upstream's plain one":
    let vars = nnnMakeVars(DefaultNnnOptions)
    check "PREFIX=/usr" in vars
    # No icon set: a Nerd Font is not required to read the listing.
    check "O_NERD=0" in vars
    check "O_EMOJI=0" in vars
    check "O_ICONS=0" in vars
    # Upstream 5.x and Nixpkgs build without readline and PCRE2.
    check "O_NORL=1" in vars
    check "O_PCRE2=0" in vars
    check "O_NOMOUSE=0" in vars
    for patch in ["O_COLEMAK=0", "O_GITSTATUS=0", "O_NAMEFIRST=0",
                  "O_RESTOREPREVIEW=0"]:
      check patch in vars

  test "the curses flags name the catalog's wide-character ncurses":
    let vars = nnnMakeVars(DefaultNnnOptions)
    check "LDLIBS_CURSES=-lncursesw -ltinfow" in vars
    # Never CFLAGS or LDLIBS themselves: a command-line assignment would
    # replace the Makefile's own `+=` additions.
    for v in vars:
      check not v.startsWith("CFLAGS=")
      check not v.startsWith("LDLIBS=")
      check not v.startsWith("CPPFLAGS=")

  test "each icon set selects exactly one switch":
    for icons in [niEmoji, niNerd, niIconsInTerminal]:
      let vars = nnnMakeVars(NnnOptions(icons: icons, mouse: true))
      var on = 0
      for v in ["O_EMOJI=1", "O_NERD=1", "O_ICONS=1"]:
        if v in vars: inc on
      check on == 1

  test "the Spack and Nixpkgs switches map to upstream's":
    let vars = nnnMakeVars(NnnOptions(icons: niNerd, pcre: true,
      readline: true, mouse: false, gitstatus: true,
      extraMakeFlags: @["O_NOX11=1"]))
    check "O_NERD=1" in vars
    check "O_PCRE2=1" in vars
    check "O_NORL=0" in vars
    check "O_NOMOUSE=1" in vars
    check "O_GITSTATUS=1" in vars
    check vars[^1] == "O_NOX11=1"

  test "the extras Nixpkgs installs are staged":
    let cmds = nnnPostInstallCommands().join("\n")
    check "make install-desktop" in cmds
    check "nnn-completion.bash" in cmds
    check "_nnn" in cmds
    check "plugins" in cmds
    check "quitcd" in cmds
