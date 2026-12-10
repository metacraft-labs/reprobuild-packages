## The `chkservice` from-source recipe and the interface it realizes.
##
## Upstream's repository is gone, so the recipe pins Debian's archived copy
## of the 0.3 tag by the digest Debian published, and patches the source so
## today's GCC, CMake and the catalog's ncurses build it. The cases below pin
## the source, the dependency set, the configure settings and the two
## source patches.
##
## The patches run as an action only under a provider (it needs the
## recipe's project root), so a unit test cannot see that action. Instead,
## with `REPRO_PACKAGES_VERIFY_DOWNLOADS=1` the last source case downloads
## the 13,644-byte tarball, checks its digest and runs the patch script on
## it the way the action does. Without the variable that case says so loudly
## and does nothing, because CI does not download sources.

import std/[os, sequtils, strutils, unittest]

import repro_core/ambient_execution

import repro_project_dsl
import ./repro
import ../../interfaces/chkservice/repro as chkserviceInterface

const RecipeRootEnv = "REPROBUILD_RECIPE_ROOT"

template withRecipeRootEnv(body: untyped) =
  let oldSet = existsEnv(RecipeRootEnv)
  let oldValue = getEnv(RecipeRootEnv)
  putEnv(RecipeRootEnv, currentSourcePath.parentDir.parentDir)
  try:
    body
  finally:
    if oldSet:
      putEnv(RecipeRootEnv, oldValue)
    else:
      delEnv(RecipeRootEnv)

proc argByName(action: BuildActionDef; name: string): PublicCliArg =
  for arg in action.call.arguments:
    if arg.name == name:
      return arg
  raise newException(ValueError, "no argument named '" & name & "'")

proc encodedValues(arg: PublicCliArg): seq[string] =
  if arg.encodedValue.len == 0:
    return @[]
  arg.encodedValue.split("\x1f")

proc findCmakeConfigureAction(): BuildActionDef =
  for action in registeredBuildActions():
    if action.call.packageName == "cmake" and
        action.call.executableName == "cmakeBin" and
        action.call.subcommand == "configure":
      return action
  raise newException(ValueError, "cmake configure action not found")

suite "chkservice source recipe":
  test "pins Debian's archived 0.3 tarball by Debian's digest":
    let spec = registeredFetchSpec("chkserviceSource")
    check spec.kind == dfkTarball
    check spec.url == ChkserviceSourceUrl
    check spec.url.startsWith("https://snapshot.debian.org/archive/debian/")
    check spec.url.endsWith("/chkservice_0.3.orig.tar.gz")
    check spec.hashAlg == dshaSha256
    check spec.hashHex ==
      "56037fd82be06d6115d0738439c23faa291d036ffe33fe590b484b045d6d180d"
    # The tarball's single top-level directory is `chkservice-0.3/`.
    check spec.extractStrip == 1
    check ChkserviceCommit.len == 40
    check ChkserviceTreeId.len == 40

  test "records the release it realizes":
    let versions = registeredVersions("chkserviceSource")
    check versions.len == 1
    check versions[0].version == "0.3"
    check versions[0].sourceRevision == "0.3"
    check versions[0].sourceRepository == ChkserviceRepository

  test "publishes the single command":
    let artifacts = registeredArtifacts("chkserviceSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "chkservice"
    check artifacts[0].kind == dakExecutable

  test "declares CMake, Ninja, GCC and pkg-config, and links systemd and ncurses":
    let native = registeredAuthoredNativeBuildDeps("chkserviceSource")
    check native == @["cmake >=3.18", "ninja >=1.10", "gcc >=11",
      "pkg-config"]
    # The catalog spells the capability pkg-config, never pkgconf.
    check not native.anyIt(it.startsWith("pkgconf"))
    let build = registeredBuildDeps("chkserviceSource")
    check build == @["systemd", "ncurses >=6.0"]
    let runtime = registeredRuntimeDeps("chkserviceSource")
    check "systemd" in runtime
    check "ncurses >=6.0" in runtime

suite "chkservice build actions":
  test "configures a Release build with the CMake 4 policy floor":
    withRecipeRootEnv:
      resetBuildActionRegistry()
      buildChkserviceSourcePackage()
      let configure = findCmakeConfigureAction()
      let cacheVars = configure.argByName("cacheVars").encodedValues()
      check "CMAKE_BUILD_TYPE=Release" in cacheVars
      check "CMAKE_POLICY_VERSION_MINIMUM=3.5" in cacheVars

  test "the patch script applies to the released source":
    if getEnv("REPRO_PACKAGES_VERIFY_DOWNLOADS") != "1":
      echo "SKIP-LOUD: the source download leg needs " &
        "REPRO_PACKAGES_VERIFY_DOWNLOADS=1; it did NOT run"
    else:
      let dir = getTempDir() / ("chkservice-patches-" & $getCurrentProcessId())
      createDir(dir / "src")
      defer: removeDir(dir)
      let archive = dir / "chkservice_0.3.orig.tar.gz"
      let fetched = uncontrolledExecCmdEx("curl -fsSL -o " &
        quoteShell(archive) & " " & quoteShell(ChkserviceSourceUrl))
      require fetched.exitCode == 0
      let digest = uncontrolledExecCmdEx("sha256sum " & quoteShell(archive))
      check digest.output.splitWhitespace()[0] == ChkserviceSourceSha256
      let unpacked = uncontrolledExecCmdEx("tar -xzf " & quoteShell(archive) &
        " --strip-components=1 -C " & quoteShell(dir / "src"))
      require unpacked.exitCode == 0
      let cpp = dir / "src" / "src" / "chk-systemd.cpp"
      let cmake = dir / "src" / "CMakeLists.txt"
      let cppBefore = readFile(cpp)
      check cppBefore.count("if (state < 0) {") == 1
      # The action runs `sh -c` in the recipe root, where the source is src/.
      let script = "set -e; " & ChkserviceSrcPatches.join("; ")
      let patched = uncontrolledExecCmdEx("sh -c " & quoteShell(script),
        workingDir = dir)
      checkpoint(patched.output)
      require patched.exitCode == 0
      # Debian's patch: exactly the three lines of the pointer comparison go.
      let cppAfter = readFile(cpp)
      check "if (state < 0) {" notin cppAfter
      check cppBefore.count("throw std::string(errorMessage);") ==
        cppAfter.count("throw std::string(errorMessage);") + 1
      check cppBefore.countLines() == cppAfter.countLines() + 3
      check "return status < 0 ? NULL : strdup(state);" in cppAfter
      let cmakeAfter = readFile(cmake)
      check "pkg_check_modules(NCURSES" notin cmakeAfter
      check "find_library(NCURSESW_LIBRARY ncursesw REQUIRED)" in cmakeAfter
      check "find_library(TINFOW_LIBRARY tinfow REQUIRED)" in cmakeAfter
      # libsystemd is still found through its pkg-config file.
      check "pkg_check_modules(SYSTEMD libsystemd REQUIRED)" in cmakeAfter

  test "the getState patch is Debian's: the pointer comparison goes":
    check ChkserviceSrcPatches[0] ==
      "sed -i '/if (state < 0) {/,+2d' src/src/chk-systemd.cpp"

  test "ncurses is found as the wide library plus split-out terminfo":
    let patch = ChkserviceSrcPatches[1]
    check patch.contains("pkg_check_modules(NCURSES ncurses REQUIRED)")
    check patch.contains("find_library(NCURSESW_LIBRARY ncursesw REQUIRED)")
    check patch.contains("find_library(TINFOW_LIBRARY tinfow REQUIRED)")
    check patch.contains("PATH_SUFFIXES ncursesw")
    check patch.endsWith(" src/CMakeLists.txt")

suite "chkservice interface":
  test "is the identity the source recipe realizes, with no other realization":
    let hits = registeredPackages().filterIt(it.packageName == "chkservice")
    check hits.len == 1
    let pkg = hits[0]
    check pkg.nixProvisioning.len == 0
    check pkg.tarballProvisioning.len == 0
    check pkg.executables.len == 1
    check pkg.executables[0].binaryName == "chkservice"
