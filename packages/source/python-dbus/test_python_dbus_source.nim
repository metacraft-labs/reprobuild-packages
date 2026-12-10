## Interface and graph-shape tests for the dbus-python source recipe.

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

suite "pythonDbusSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonDbusSource")
    check spec.url == DbusPythonSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("-" & DbusPythonVersion & ".tar.gz")
    check spec.hashHex == DbusPythonSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("pythonDbusSource")
    check versions.len == 1
    check versions[0].version == DbusPythonVersion
    check versions[0].sourceRevision == "dbus-python-" & DbusPythonVersion
    check versions[0].sourceUrl == DbusPythonSourceUrl
    check versions[0].sourceRepository == DbusPythonSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("pythonDbusSource") ==
      @DbusPythonNativeBuildDeps
    check registeredBuildDeps("pythonDbusSource") == @DbusPythonBuildDeps
    check registeredRuntimeDeps("pythonDbusSource") == @DbusPythonBuildDeps

  test "configures Meson for the catalog interpreter without fallbacks":
    resetBuildActionRegistry()
    buildPythonDbusSourcePackage()
    let setupAction = findMesonSetupAction()
    let options = setupAction.argByName("options").encodedValues()
    for option in DbusPythonConfigureOptions:
      check option in options
    check "python=python3" in options
    check setupAction.argByName("wrapMode").encodedValue == "nofallback"
    check setupAction.readOnlyRoots == @["./src"]
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "publishes the installed modules as one files collection":
    let artifacts = registeredArtifacts("pythonDbusSource")
    check artifacts.mapIt(it.artifactName) == @["dbusPythonModules"]
    check artifacts[0].packageName == "pythonDbusSource"

  test "builds the GLib main-loop integration against libdbus and GLib":
    let deps = registeredBuildDeps("pythonDbusSource")
    check "dbus >=1.8" in deps
    check "glib2 >=2.40" in deps
    check "tests=disabled" in DbusPythonConfigureOptions

  test "byte-compiles at install time with hash-based, reproducible pyc files":
    resetBuildActionRegistry()
    buildPythonDbusSourcePackage()
    var mesonEdges = 0
    for action in registeredBuildActions():
      if action.call.packageName != "meson":
        continue
      inc mesonEdges
      check ("SOURCE_DATE_EPOCH", "315532800") in action.env
    check mesonEdges > 0
    # Byte-compilation stays on: the store is read-only at run time.
    for option in findMesonSetupAction().argByName("options").encodedValues():
      check not option.startsWith("python.bytecompile")
