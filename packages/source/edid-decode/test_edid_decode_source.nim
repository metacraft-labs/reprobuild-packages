## Interface and graph-shape tests for the edid-decode source recipe.

import std/[os, sequtils, strutils, tempfiles, unittest]

import repro_core/ambient_execution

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

const
  RootMesonFixture = """
i18n_gettext_arguments = ['--directory=' + source_root]
subdir('libdvbv5-po')
subdir('v4l-utils-po')

subdir('lib')

if get_option('v4l-utils')
    subdir('utils')
    subdir('contrib')
else
    ir_bpf_enabled = false
endif

subdir('doc')
"""
  PrunedRootMeson = """
i18n_gettext_arguments = ['--directory=' + source_root]


if get_option('v4l-utils')
    subdir('utils')
else
    ir_bpf_enabled = false
endif

subdir('doc')
"""

proc applyPrunePatches(root: string): string =
  ## Runs every pruning patch from `root`, as the patch edge does from the
  ## recipe root, and returns the combined output of any that failed.
  let shellPath = uncontrolledFindExe("sh")
  for patch in EdidDecodePrunePatches:
    let run = uncontrolledExecCmdEx(quoteShellCommand(@[shellPath, "-ec",
      patch]), workingDir = root)
    if run.exitCode != 0:
      result.add(run.output)

suite "edidDecodeSource source recipe":
  test "pins the v4l-utils release tarball":
    let spec = registeredFetchSpec("edidDecodeSource")
    check spec.url == EdidDecodeSourceUrl
    check spec.url ==
      "https://linuxtv.org/downloads/v4l-utils/v4l-utils-1.32.0.tar.xz"
    check spec.hashHex == EdidDecodeSourceHash
    check spec.hashHex.len == 64
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("edidDecodeSource")
    check versions.len == 1
    check versions[0].version == EdidDecodeVersion
    check versions[0].sourceRevision == "v4l-utils-" & EdidDecodeVersion
    check versions[0].sourceUrl == EdidDecodeSourceUrl
    check versions[0].sourceRepository == EdidDecodeSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("edidDecodeSource") ==
      @EdidDecodeNativeBuildDeps
    for tool in ["sh", "sed", "bash", "grep", "perl", "linux-headers"]:
      check tool in registeredAuthoredNativeBuildDeps("edidDecodeSource")
    check registeredBuildDeps("edidDecodeSource").len == 0
    check registeredRuntimeDeps("edidDecodeSource").len == 0

  test "prunes the v4l-utils project to edid-decode":
    check EdidDecodePrunePatches.len == 2
    let root = EdidDecodePrunePatches[0]
    check root.startsWith("sed -i ")
    check root.endsWith(" src/meson.build")
    for dropped in ["subdir('libdvbv5-po')", "subdir('v4l-utils-po')",
        "subdir('lib')", "    subdir('contrib')"]:
      check ("/^" & dropped & "$/d") in root
    # `utils` and `doc` stay: edid-decode lives under `utils`, and `doc`
    # returns early with Doxygen disabled.
    check "subdir('utils')" notin root
    check "subdir('doc')" notin root
    let utils = EdidDecodePrunePatches[1]
    check utils ==
      """printf "ir_bpf_enabled = false\nsubdir('edid-decode')\n" > src/utils/meson.build"""

  test "configures Meson with every optional component off":
    resetBuildActionRegistry()
    buildEdidDecodeSourcePackage()
    let setupAction = findMesonSetupAction()
    let options = setupAction.argByName("options").encodedValues()
    for option in EdidDecodeMesonOptions:
      check option in options
    for feature in ["jpeg", "libdvbv5", "bpf", "gconv", "qv4l2", "qvidcap",
        "v4l2-tracer", "doxygen-doc"]:
      check (feature & "=disabled") in options
    check "v4l-plugins=false" in options
    check "v4l-wrappers=false" in options
    # The utilities stay on: they are what builds edid-decode.
    check not options.anyIt(it.startsWith("v4l-utils="))
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake"]

  test "publishes the edid-decode executable":
    let artifacts = registeredArtifacts("edidDecodeSource")
    check artifacts.mapIt(it.artifactName) == @["edid-decode"]
    check artifacts[0].packageName == "edidDecodeSource"
    check artifacts[0].kind == dakExecutable

  when defined(linux):
    test "the pruning patches leave the root project and utils/ as intended":
      let root = createTempDir("edid-decode prune ", "")
      defer: removeDir(root)
      createDir(root / "src/utils")
      writeFile(root / "src/meson.build", RootMesonFixture)
      writeFile(root / "src/utils/meson.build",
        "subdir('cec-ctl')\nsubdir('edid-decode')\nsubdir('keytable')\n")
      check applyPrunePatches(root) == ""
      check readFile(root / "src/meson.build") == PrunedRootMeson
      check readFile(root / "src/utils/meson.build") ==
        "ir_bpf_enabled = false\nsubdir('edid-decode')\n"
      # A rerun of the patch edge changes nothing.
      check applyPrunePatches(root) == ""
      check readFile(root / "src/meson.build") == PrunedRootMeson
      check readFile(root / "src/utils/meson.build") ==
        "ir_bpf_enabled = false\nsubdir('edid-decode')\n"
