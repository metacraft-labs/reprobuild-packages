## Interface and graph-shape tests for the PyGObject source recipe.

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

suite "pythonGobjectSource source recipe":
  test "pins the PyPI sdist":
    let spec = registeredFetchSpec("pythonGobjectSource")
    check spec.url == PygobjectSourceUrl
    check spec.url.startsWith("https://files.pythonhosted.org/packages/")
    check spec.url.endsWith("-" & PygobjectVersion & ".tar.gz")
    check spec.hashHex == PygobjectSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("pythonGobjectSource")
    check versions.len == 1
    check versions[0].version == PygobjectVersion
    check versions[0].sourceRevision == PygobjectVersion
    check versions[0].sourceUrl == PygobjectSourceUrl
    check versions[0].sourceRepository == PygobjectSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("pythonGobjectSource") ==
      @PygobjectNativeBuildDeps
    check registeredBuildDeps("pythonGobjectSource") == @PygobjectBuildDeps
    check registeredRuntimeDeps("pythonGobjectSource") == @PygobjectRuntimeDeps

  test "configures Meson for the catalog interpreter without fallbacks":
    resetBuildActionRegistry()
    buildPythonGobjectSourcePackage()
    let setupAction = findMesonSetupAction()
    let options = setupAction.argByName("options").encodedValues()
    for option in PygobjectConfigureOptions:
      check option in options
    check "python=python3" in options
    check setupAction.argByName("wrapMode").encodedValue == "nofallback"
    check setupAction.readOnlyRoots == @["./src"]
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "publishes the installed modules as one files collection":
    let artifacts = registeredArtifacts("pythonGobjectSource")
    check artifacts.mapIt(it.artifactName) == @["pygobjectModules"]
    check artifacts[0].packageName == "pythonGobjectSource"

  test "stays on the libgirepository-1.0 series":
    # 3.52 and later need GLib's girepository-2.0, which the catalog's
    # GLib recipes do not publish.
    check PygobjectVersion.startsWith("3.50.")
    check "gobject-introspection >=1.64" in registeredBuildDeps("pythonGobjectSource")

  test "needs neither cairo nor the scanner":
    check "pycairo=disabled" in PygobjectConfigureOptions
    check "tests=false" in PygobjectConfigureOptions
    for dep in registeredAuthoredNativeBuildDeps("pythonGobjectSource") &
        registeredBuildDeps("pythonGobjectSource"):
      check not dep.startsWith("cairo")
      check not dep.startsWith("pycairo")
    # libgirepository is linked; g-ir-scanner is never run.
    for dep in registeredAuthoredNativeBuildDeps("pythonGobjectSource"):
      check not dep.startsWith("gobject-introspection")

  test "carries the GLib typelibs into the runtime closure":
    check "glib2-introspection" in registeredRuntimeDeps("pythonGobjectSource")

  test "byte-compiles at install time with hash-based, reproducible pyc files":
    resetBuildActionRegistry()
    buildPythonGobjectSourcePackage()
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
