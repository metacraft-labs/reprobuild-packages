## Interface and graph-shape tests for the power-profiles-daemon source
## recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro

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

proc findMesonSetupAction(): BuildActionDef =
  for action in registeredBuildActions():
    if action.call.packageName == "meson" and
        action.call.executableName == "mesonBin" and
        action.call.subcommand == "setup":
      return action
  raise newException(ValueError, "meson setup action not found")

const Package = "powerProfilesDaemonSource"

suite "powerProfilesDaemonSource source recipe":
  test "pins the GitLab tag archive":
    let spec = registeredFetchSpec(Package)
    check spec.url == PowerProfilesDaemonSourceUrl
    check spec.url.startsWith(
      PowerProfilesDaemonSourceRepository & "/-/archive/")
    check spec.url.endsWith(
      "/power-profiles-daemon-" & PowerProfilesDaemonVersion & ".tar.gz")
    check spec.hashHex == PowerProfilesDaemonSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions(Package)
    check versions.len == 1
    check versions[0].version == PowerProfilesDaemonVersion
    check versions[0].sourceRevision == PowerProfilesDaemonVersion
    check versions[0].sourceUrl == PowerProfilesDaemonSourceUrl
    check versions[0].sourceRepository == PowerProfilesDaemonSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps(Package) ==
      @PowerProfilesDaemonNativeBuildDeps
    check registeredBuildDeps(Package) == @PowerProfilesDaemonBuildDeps
    check registeredRuntimeDeps(Package) == @PowerProfilesDaemonRuntimeDeps

  test "the command-line client finds python-gobject at run time":
    let runtime = registeredRuntimeDeps(Package)
    check "python3" in runtime
    check "python-gobject" in runtime
    check "glib2-introspection" in runtime

  test "installs units, D-Bus files and polkit policy under its own /usr":
    resetBuildActionRegistry()
    buildPowerProfilesDaemonSourcePackage()
    let setupAction = findMesonSetupAction()
    let options = setupAction.argByName("options").encodedValues()
    for option in PowerProfilesDaemonConfigureOptions:
      check option in options
    check "systemdsystemunitdir=/usr/lib/systemd/system" in options
    check setupAction.readOnlyRoots == @["./src"]
    var mesonEdges = 0
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]
      if action.call.packageName == "meson":
        inc mesonEdges
        check ("PKG_CONFIG_POLKIT_GOBJECT_1_POLICYDIR",
          "/usr/share/polkit-1/actions") in action.env
    check mesonEdges > 0

  test "builds without the developer-only tools":
    for option in ["tests=false", "pylint=disabled", "gtk_doc=false",
        "manpage=disabled", "bashcomp=disabled"]:
      check option in PowerProfilesDaemonConfigureOptions
    check "libxml2" in registeredAuthoredNativeBuildDeps(Package)

  test "publishes the daemon and the client":
    let artifacts = registeredArtifacts(Package)
    check artifacts.mapIt(it.artifactName) ==
      @["powerProfilesDaemon", "powerprofilesctl"]
    for artifact in artifacts:
      check artifact.packageName == Package
      check artifact.kind == dakExecutable
