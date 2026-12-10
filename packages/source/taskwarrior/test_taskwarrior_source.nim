## Contract tests for the Taskwarrior source recipe: the pinned release, the
## pinned crate closure, the dependency interface, the `tlsNativeRoots`
## option and the order of the vendor step before CMake.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor

import ./repro

const ManifestPath = currentSourcePath().parentDir / "cargo-vendor.manifest"

proc actionText(action: BuildActionDef): string =
  for arg in action.call.arguments:
    result.add(arg.encodedValue.replace('\x1f', ' '))
    result.add(' ')

suite "taskwarriorSource source recipe":
  test "pins the upstream release asset":
    let spec = registeredFetchSpec("taskwarriorSource")
    check spec.url == TaskwarriorSourceUrl
    check spec.url.startsWith(TaskwarriorSourceRepository &
      "/releases/download/v" & TaskwarriorVersion & "/")
    check spec.hashHex == TaskwarriorSourceHash
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("taskwarriorSource")
    check versions.len == 1
    check versions[0].version == TaskwarriorVersion
    check versions[0].sourceRevision == "v" & TaskwarriorVersion
    check versions[0].sourceUrl == TaskwarriorSourceUrl
    check versions[0].sourceRepository == TaskwarriorSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("taskwarriorSource") ==
      @TaskwarriorNativeBuildDeps
    check registeredBuildDeps("taskwarriorSource") == @TaskwarriorBuildDeps
    check registeredRuntimeDeps("taskwarriorSource") == @TaskwarriorBuildDeps
    # rustc links through `cc`, and the crates' build scripts compile C.
    check "gcc >=11" in registeredAuthoredNativeBuildDeps("taskwarriorSource")

  test "the tlsNativeRoots configurable is registered and defaults to on":
    check TaskwarriorTlsNativeRootsConfigKey in registeredConfigKeys()
    check readConfigurable[bool](TaskwarriorTlsNativeRootsConfigKey)
    check taskwarriorTlsNativeRootsRequested()
    check taskwarriorCmakeOptions(true) ==
      @TaskwarriorCmakeOptions & @["ENABLE_TLS_NATIVE_ROOTS=ON"]
    check taskwarriorCmakeOptions(false) ==
      @TaskwarriorCmakeOptions & @["ENABLE_TLS_NATIVE_ROOTS=OFF"]

  test "never downloads Corrosion and keeps cargo offline":
    check "TASK_USE_CORROSION_SUBMODULE=ON" in TaskwarriorCmakeOptions
    check "FETCHCONTENT_FULLY_DISCONNECTED=ON" in TaskwarriorCmakeOptions
    let env = taskwarriorCargoEnv("/r/src/.cargo")
    check ("CARGO_HOME", "/r/src/.cargo") in env
    check ("CARGO_NET_OFFLINE", "true") in env

  test "configures upstream's CMake project with the declared options":
    resetBuildActionRegistry()
    buildTaskwarriorSourcePackage()
    var configures = 0
    for action in registeredBuildActions():
      if action.call.packageName != "cmake":
        continue
      let text = action.actionText()
      if "Ninja" in text:
        inc configures
        for option in taskwarriorCmakeOptions():
          check option in text
    check configures == 1

  test "publishes the task executable":
    let artifacts = registeredArtifacts("taskwarriorSource")
    check artifacts.mapIt(it.artifactName) == @["task"]
    check artifacts[0].kind == dakExecutable

suite "taskwarriorSource vendored crate closure":
  test "every line parses and the count is the pinned one":
    let plan = parseVendorManifest(readFile(ManifestPath))
    check plan.len == TaskwarriorCrateCount

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(ManifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "holds the bridge generator Corrosion builds, at the cxx version":
    let plan = parseVendorManifest(readFile(ManifestPath))
    let cxx = plan.filterIt(it.name == "cxx")
    let cmd = plan.filterIt(it.name == "cxxbridge-cmd")
    check cxx.len == 1
    check cmd.len == 1
    check cmd[0].version == cxx[0].version
    check plan.anyIt(it.name == "taskchampion")
    check not plan.anyIt(it.name == "taskchampion-lib")

  test "the vendor step runs after the fetch and before CMake configures":
    let root = getTempDir() / "repro-taskwarrior-order-" & $getCurrentProcessId()
    createDir(root)
    defer: removeDir(root)
    copyFile(ManifestPath, root / "cargo-vendor.manifest")
    resetBuildActionRegistry()
    let stamp = root / ".repro" / "fetch" / (TaskwarriorSourceHash & ".stamp")
    let fetch = buildAction(id = "fetch-under-test",
      call = inlineExecCall(@["true"]), outputs = @[stamp])
    let configure = buildAction(id = "configure-under-test",
      call = inlineExecCall(@["true"]), inputs = @[root / "input"])
    let vendor = orderAfterCargoVendor("taskwarriorSource", root,
      configure.id)
    check fetch.id in vendor.deps
    check stamp in vendor.inputs
    var configureInputs: seq[string] = @[]
    for action in registeredBuildActions():
      if action.id == configure.id:
        configureInputs = action.inputs
    check configureInputs == @[root / "input"] & vendor.outputs
    for action in inferDeclaredActionDeps(registeredBuildActions(), root):
      if action.id == configure.id:
        check vendor.id in action.deps
