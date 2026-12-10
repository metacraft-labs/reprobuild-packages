## Interface and graph-shape tests for the proxychains-ng source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import "../../interfaces/proxychains-ng/repro" as proxychainsNgInterface

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureAction(): BuildActionDef =
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return action
  raise newException(ValueError, "configure action not found")

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

suite "proxychainsNgSource source recipe":
  test "pins the upstream 4.18 release asset":
    let spec = registeredFetchSpec("proxychainsNgSource")
    check spec.url == ProxychainsNgSourceUrl
    check spec.url.startsWith(ProxychainsNgSourceRepository &
      "/releases/download/v4.18/")
    check spec.hashHex == ProxychainsNgSourceSha256
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("proxychainsNgSource")
    check versions.len == 1
    check versions[0].version == ProxychainsNgVersion
    check versions[0].sourceRevision == "v" & ProxychainsNgVersion
    check versions[0].sourceUrl == ProxychainsNgSourceUrl
    check versions[0].sourceRepository == ProxychainsNgSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("proxychainsNgSource") ==
      @ProxychainsNgNativeBuildDeps
    check registeredBuildDeps("proxychainsNgSource").len == 0
    check registeredRuntimeDeps("proxychainsNgSource").len == 0

  test "configures in the source tree with the system configuration directory":
    resetBuildActionRegistry()
    buildProxychainsNgSourcePackage()
    let script = configureAction().argValues("argv")[2]
    # The hand-written configure writes config.mak where it runs, beside
    # the upstream Makefile, so configure runs inside the source tree.
    check "mkdir -p src && cd src && " in script
    check script.endsWith("../src/configure --prefix=/usr " &
      ProxychainsNgConfigureOptions.join(" "))
    check "rm -rf" notin script
    # The install target is appended before configure runs, and guarded.
    check script.startsWith("set -e; " & ProxychainsNgInstallTargetPatch & "; ")
    check ProxychainsNgInstallTargetPatch.startsWith(
      "grep -q '^repro_install:' ./src/Makefile || ")
    check ProxychainsNgInstallTargetPatch.endsWith(
      "repro_install: " & ProxychainsNgInstallTargets.join(" ") &
      "\\n' >> ./src/Makefile")

  test "builds and installs with the upstream Makefile and gcc":
    resetBuildActionRegistry()
    buildProxychainsNgSourcePackage()
    check ("CC", "gcc") in configureAction().env
    var builds, installs = 0
    for action in makeActions():
      let targets = action.argValues("targets")
      if targets.len == 0:
        inc builds
      elif targets == @["repro_install"]:
        inc installs
        check action.argValues("vars").anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "publishes the launcher, the daemon and the preload library":
    let artifacts = registeredArtifacts("proxychainsNgSource")
    check artifacts.mapIt(it.artifactName) ==
      @["proxychains4", "proxychains4Daemon", "libproxychains4"]
    check artifacts.mapIt(it.kind) ==
      @[dakExecutable, dakExecutable, dakLibrary]

    let declared = registeredArtifacts("proxychains-ng")
    check declared.mapIt(it.artifactName) == artifacts.mapIt(it.artifactName)
    check declared.mapIt(it.kind) == artifacts.mapIt(it.kind)
