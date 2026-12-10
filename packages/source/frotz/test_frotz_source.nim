## Contract test for the from-source `frotzSource` recipe: the release pin,
## the declared dependencies and the `make` variables that select the
## silent curses build. It does not replace a real build.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

const ExpectedHash =
  "e3d6912ff94bca724759fe59aa222c1ee23aa4d35ffa15a0b40f72f97887d871"

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc makeActions(): seq[BuildActionDef] =
  resetBuildActionRegistry()
  buildFrotzSourcePackage()
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "frotzSource from-source recipe":
  test "pins the IF Archive release tarball":
    let spec = registeredFetchSpec("frotzSource")
    check spec.packageName == "frotzSource"
    check spec.kind == dfkTarball
    check spec.url ==
      "https://www.ifarchive.org/if-archive/infocom/interpreters/frotz/frotz-2.55.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ExpectedHash
    check spec.extractStrip == 1

  test "records the release version":
    let versions = registeredVersions("frotzSource")
    check versions.len == 1
    check versions[0].version == "2.55"
    check FrotzVersion == "2.55"

  test "builds against the catalog's ncurses and nothing for sound":
    check registeredBuildDeps("frotzSource") == @["ncurses >=6.0"]
    check registeredRuntimeDeps("frotzSource") == @["ncurses >=6.0"]
    for tool in ["make", "gcc >=11", "install"]:
      check tool in registeredAuthoredNativeBuildDeps("frotzSource")
    for lib in ["libao", "libsndfile", "libvorbis", "libmodplug",
                "libsamplerate"]:
      check not registeredBuildDeps("frotzSource").anyIt(it.startsWith(lib))

  test "declares the frotz executable":
    let artifacts = registeredArtifacts("frotzSource")
    check artifacts.mapIt(it.artifactName) == @["frotz"]
    check artifacts[0].kind == dakExecutable

  test "builds and installs the curses front end without sound":
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argValues("vars")
      for value in ["SOUND_TYPE=none", "CURSES_LDFLAGS=-lncursesw -ltinfow",
                    "NO_PKGCONF=yes", "PREFIX=/usr", "RANLIB=ranlib"]:
        check value in vars
      # The Makefile's `-std=c99` lives in CFLAGS; overriding it drops that.
      check not vars.anyIt(it.startsWith("CFLAGS="))
      # Upstream's curses flags (`-D_XOPEN_SOURCE_EXTENDED`) stay its own.
      check not vars.anyIt(it.startsWith("CURSES_CFLAGS="))
      check not vars.anyIt(it.startsWith("SOUND_TYPE=ao"))
      let targets = action.argValues("targets")
      if targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
      else:
        check targets.len == 0
        inc builds
    check builds == 1
    check installs == 1
