## Contract test for the from-source `hstrSource` recipe: the release pin,
## the declared dependencies, the configure flags and the
## `bashCompletion` option. It does not replace a real build.

import std/[strutils, unittest]

import repro_project_dsl

import ./repro

const ExpectedUrl =
  "https://github.com/dvorka/hstr/releases/download/v3.3/hstr-3.3.0-tarball.tgz"
const ExpectedHash =
  "2e030cb0575d57d7d4010602b9bbaa1e7362c11ad349b109f823fad30c69dd10"

proc argValues(action: BuildActionDef; name: string): seq[string] =
  for arg in action.call.arguments:
    if arg.name == name and arg.encodedValue.len > 0:
      return arg.encodedValue.split('\x1f')
  @[]

proc configureCommand(): string =
  resetBuildActionRegistry()
  buildHstrSourcePackage()
  for action in registeredBuildActions():
    let argv = action.argValues("argv")
    if argv.len == 3 and argv[0 .. 1] == @["sh", "-c"] and
        "../src/configure " in argv[2]:
      return argv[2]
  raise newException(ValueError, "configure action not found")

suite "hstrSource from-source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("hstrSource")
    check spec.packageName == "hstrSource"
    check spec.kind == dfkTarball
    check spec.url == ExpectedUrl
    check spec.url == HstrTarballUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ExpectedHash
    check spec.extractStrip == 1

  test "records the release version":
    check registeredVersions("hstrSource").len == 1
    check HstrVersion == "3.3.0"

  test "builds against the catalog's ncurses and readline":
    for dep in ["ncurses >=6.0", "readline >=8.0"]:
      check dep in registeredBuildDeps("hstrSource")
      check dep in registeredRuntimeDeps("hstrSource")
    for tool in ["awk", "diff", "make", "gcc >=11", "pkg-config"]:
      check tool in registeredAuthoredNativeBuildDeps("hstrSource")
      check tool notin registeredBuildDeps("hstrSource")

  test "declares the hstr executable":
    var names: seq[string] = @[]
    for artifact in registeredArtifacts("hstrSource"):
      check artifact.kind == dakExecutable
      names.add(artifact.artifactName)
    check names == @["hstr"]

  test "configure keeps the host out of the build":
    let command = configureCommand()
    check "../src/configure --prefix=/usr " in command
    check "ac_cv_file__tmp_hstr_ms_wsl=no" in command
    check "LIBS=-ltinfow" in command

  test "configure keeps the C library's malloc":
    ## AC_FUNC_MALLOC's run test cannot load the readline and ncurses built
    ## for hstr, and a failed probe links against a missing `rpl_malloc`.
    check "ac_cv_func_malloc_0_nonnull=yes" in configureCommand()

  test "bash completion installs under the prefix by default":
    check hstrBashCompletionRequested()
    let command = configureCommand()
    check "--with-bash-completion-dir=/usr/share/bash-completion/completions" in
      command
    check "--without-bash-completion-dir" notin command

  test "turning bashCompletion off skips the completion script":
    setConfigurable[bool](HstrBashCompletionConfigKey, false)
    try:
      check not hstrBashCompletionRequested()
      let command = configureCommand()
      check "--without-bash-completion-dir" in command
      check "--with-bash-completion-dir=" notin command
    finally:
      resetConfigurable(HstrBashCompletionConfigKey)
    check hstrBashCompletionRequested()
