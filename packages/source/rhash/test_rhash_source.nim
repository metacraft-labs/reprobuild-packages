## The RHash from-source recipe and the interface it realizes.
##
## The recipe and `packages/interfaces/rhash` describe one package; the last
## suite reads the interface back so a version bump on one side without the
## other fails here rather than at a consumer's resolve.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../../interfaces/rhash/repro as rhashInterface

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

proc encodedValues(arg: PublicCliArg): seq[string] =
  if arg.encodedValue.len > 0:
    arg.encodedValue.split('\x1f')
  else:
    @[]

proc configureScript(): string =
  ## The script of the action that configures and copies the tree, from a
  ## fresh registration.
  resetBuildActionRegistry()
  buildRhashSourcePackage()
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if "cp -aL" in arg.encodedValue:
        return arg.encodedValue
  raise newException(ValueError, "no configure action")

suite "rhash source recipe":
  test "pins upstream's SourceForge tarball":
    let spec = registeredFetchSpec("rhashSource")
    check spec.kind == dfkTarball
    check spec.url ==
      "https://downloads.sourceforge.net/project/rhash/rhash/1.4.6/rhash-1.4.6-src.tar.gz"
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "9f6019cfeeae8ace7067ad22da4e4f857bb2cfa6c2deaa2258f55b2227ec937a"
    check spec.extractStrip == 1

    let versions = registeredVersions("rhashSource")
    check versions.len == 1
    check versions[0].version == RhashVersion
    check versions[0].sourceRevision == "v" & RhashVersion
    check versions[0].sourceUrl == RhashSourceUrl
    check versions[0].sourceRepository == RhashSourceRepository

  test "builds against the catalog's OpenSSL":
    check registeredAuthoredNativeBuildDeps("rhashSource") ==
      @RhashNativeBuildDeps
    check registeredBuildDeps("rhashSource") == @RhashBuildDeps
    check registeredRuntimeDeps("rhashSource") == @RhashRuntimeDeps

  test "publishes the command and the library":
    let artifacts = registeredArtifacts("rhashSource")
    check artifacts.mapIt(it.artifactName) == @["rhash", "librhash"]
    check artifacts.mapIt(it.kind) == @[dakExecutable, dakLibrary]
    check artifacts.allIt(it.packageName == "rhashSource")

  test "configures in the source tree with nixpkgs' flags before the copy":
    let script = configureScript()
    let configure = "(cd src && ./configure --prefix=/usr --disable-static " &
      "--disable-lib-static --enable-openssl --disable-shani)"
    check configure in script
    check script.find(configure) < script.find("cp -aL")
    # The hand-written script rejects autoconf's options.
    check "--host" notin script
    check "--disable-dependency-tracking" notin script

  test "installs through the target that chains the four install steps":
    let script = configureScript()
    check "grep -q '^repro-install:' src/Makefile ||" in script
    check ("printf '\\nrepro-install:\\n\\t$(MAKE) install\\n" &
      "\\t$(MAKE) install-lib-headers\\n\\t$(MAKE) install-lib-so-link\\n" &
      "\\t$(MAKE) install-pkg-config\\n' >> src/Makefile") in script
    var builds, installs = 0
    for action in registeredBuildActions():
      if action.call.packageName != "make":
        continue
      let targets = action.argByName("targets").encodedValues()
      let vars = action.argByName("vars").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["repro-install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

suite "rhash options":
  test "both options are registered with their defaults":
    check RhashOpensslConfigKey in registeredConfigKeys()
    check RhashShaniConfigKey in registeredConfigKeys()
    check readConfigurable[bool](RhashOpensslConfigKey)
    check not readConfigurable[bool](RhashShaniConfigKey)
    check rhashConfiguredFlags() == rhashConfigureFlags(true, false)

  test "turning openssl off disables the script's detection":
    setConfigurable[bool](RhashOpensslConfigKey, false)
    try:
      let script = configureScript()
      check "--disable-openssl" in script
      check "--enable-openssl" notin script
    finally:
      resetConfigurable(RhashOpensslConfigKey)
    check "--enable-openssl" in configureScript()

  test "turning shani on leaves the script's detection on":
    setConfigurable[bool](RhashShaniConfigKey, true)
    try:
      check "--disable-shani" notin configureScript()
    finally:
      resetConfigurable(RhashShaniConfigKey)
    check "--disable-shani" in configureScript()

suite "rhash interface":
  test "names the version, command and library the recipe builds":
    let hits = registeredPackages().filterIt(it.packageName == "rhash")
    check hits.len == 1
    if hits.len == 1:
      check hits[0].executables.mapIt(it.exportName) == @["rhash"]
      check hits[0].libraries.mapIt(it.name) == @["librhash"]
      check hits[0].tarballProvisioning.len == 0
    let versions = registeredVersions("rhash")
    check versions.len == 1
    check versions[0].version == RhashVersion
    check versions[0].sourceRepository == RhashSourceRepository
