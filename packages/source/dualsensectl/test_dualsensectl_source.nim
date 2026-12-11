## Interface and graph-shape tests for the dualsensectl source recipe.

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

suite "dualsensectlSource source recipe":
  test "pins the v0.7 commit as a git archive":
    let spec = registeredFetchSpec("dualsensectlSource")
    check spec.kind == dfkGitArchive
    check spec.gitRevision == "6fd638877a276b41a06d20242b371c276aae5cdc"
    check spec.hashHex == DualsensectlArchiveSha256
    check spec.hashAlg == dshaSha256
    # A git archive has no top-level directory to strip.
    check spec.extractStrip == 0
    # The tree id is git-version independent; the archive hash is not.
    check DualsensectlTreeId.len == 40

    let versions = registeredVersions("dualsensectlSource")
    check versions.len == 1
    check versions[0].version == DualsensectlVersion
    check versions[0].sourceRevision == DualsensectlCommit
    check versions[0].sourceUrl == DualsensectlGitUrl
    check versions[0].sourceRepository == DualsensectlSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("dualsensectlSource") ==
      @DualsensectlNativeBuildDeps
    check registeredBuildDeps("dualsensectlSource") == @DualsensectlBuildDeps
    check registeredRuntimeDeps("dualsensectlSource") ==
      @DualsensectlBuildDeps

  test "builds with Meson at upstream's defaults":
    resetBuildActionRegistry()
    buildDualsensectlSourcePackage()
    let setupAction = findMesonSetupAction()
    check setupAction.argByName("prefix").encodedValue == "/usr"
    check setupAction.argByName("wrapMode").encodedValue == "nodownload"
    for action in registeredBuildActions():
      check action.call.packageName notin ["autotools", "cmake", "make"]

  test "installs the bash and zsh completions upstream ships":
    check "completion/dualsensectl" in DualsensectlCompletionsPatch
    check "'bash-completion' / 'completions'" in DualsensectlCompletionsPatch
    check "completion/_dualsensectl" in DualsensectlCompletionsPatch
    check "'zsh' / 'site-functions'" in DualsensectlCompletionsPatch
    check DualsensectlCompletionsPatch.endsWith(">> src/meson.build")
    # Unit tests register no patch action (no project root), so check that
    # the recipe hands the patch to meson_package.
    const recipeText = staticRead("repro.nim")
    check "srcPatches = @[DualsensectlCompletionsPatch]" in recipeText

  test "publishes the program":
    let artifacts = registeredArtifacts("dualsensectlSource")
    check artifacts.mapIt(it.artifactName) == @["dualsensectl"]
    check artifacts[0].packageName == "dualsensectlSource"
    check artifacts[0].kind == dakExecutable
