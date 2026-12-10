## Contract tests for the perf source recipe.

import std/[sequtils, strutils, unittest]

import repro_project_dsl

import ./repro
import ../kernel/repro as kernel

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

proc makeActions(): seq[BuildActionDef] =
  for action in registeredBuildActions():
    if action.call.packageName == "make":
      result.add(action)

proc argvValues(): seq[string] =
  for action in registeredBuildActions():
    for arg in action.call.arguments:
      if arg.name == "argv":
        result.add(arg.encodedValue)

const PerfConfigKeys = [
  PerfLibtraceeventConfigKey, PerfSystemLibbpfConfigKey, PerfXzConfigKey,
  PerfZstdConfigKey, PerfLibcapConfigKey, PerfLibcryptoConfigKey,
  PerfJeventsConfigKey,
]

suite "perfSource source recipe":
  test "pins the same kernel tarball as the kernel recipe":
    let spec = registeredFetchSpec("perfSource")
    let kernelSpec = registeredFetchSpec("kernelSource")
    check spec.url == PerfSourceUrl
    check spec.url == kernelSpec.url
    check spec.hashHex == PerfSourceHash
    check spec.hashHex == kernelSpec.hashHex
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

    let versions = registeredVersions("perfSource")
    check versions.len == 1
    check versions[0].version == PerfVersion
    check versions[0].version == registeredVersions("kernelSource")[0].version
    check versions[0].sourceRevision == "v6.6.142"
    check versions[0].sourceUrl == PerfSourceUrl
    check versions[0].sourceRepository == PerfSourceRepository

  test "declares the complete source dependency interface":
    check registeredAuthoredNativeBuildDeps("perfSource") ==
      @PerfNativeBuildDeps
    check registeredBuildDeps("perfSource") == @PerfBuildDeps
    check registeredRuntimeDeps("perfSource") == @PerfBuildDeps
    # libtracefs is linked when found, though no perf 6.6 source uses it.
    check registeredBuildDeps("perfSource").allIt(
      not it.startsWith("libtracefs"))

  test "configurables are registered and default on":
    for key in PerfConfigKeys:
      check key in registeredConfigKeys()
      check readConfigurable[bool](key)
    check perfMakeVarsRequested() == perfMakeVars()

  test "make assignments: undeclared libraries off, declared ones probed":
    let vars = perfMakeVars()
    check vars == @PerfBaseMakeVars & @["LIBBPF_DYNAMIC=1"]
    for knob in ["NO_LIBUNWIND=1", "NO_SLANG=1", "NO_LIBPFM4=1",
                 "NO_LIBPERL=1", "NO_LIBPYTHON=1", "NO_LIBBABELTRACE=1",
                 "NO_LIBNUMA=1", "NO_LIBDEBUGINFOD=1", "WERROR=0"]:
      check knob in vars
    # perf tests these with ifdef: any value, even 0, turns them on.
    for name in ["BUILD_BPF_SKEL", "GTK2", "BUILD_NONDISTRO"]:
      check vars.allIt(not it.startsWith(name & "="))
    let off = perfMakeVars(libtraceevent = false, systemLibbpf = false,
      xz = false, zstd = false, libcap = false, libcrypto = false,
      jevents = false)
    check off == @PerfBaseMakeVars & @["NO_LIBTRACEEVENT=1", "NO_LZMA=1",
      "NO_LIBZSTD=1", "NO_LIBCAP=1", "NO_LIBCRYPTO=1", "NO_JEVENTS=1"]

  test "forwards the build to tools/perf and installs install-tools":
    check PerfForwardingMakefile.contains("$(MAKE) -C tools/perf\\n")
    check PerfForwardingMakefile.contains(
      "$(MAKE) -C tools/perf install-tools\\n")
    check PerfForwardingMakefile.endsWith("> ./src/GNUmakefile")
    # Every other target, such as `kernelversion`, which perf's version
    # stamp asks the top-level tree for, reaches the kernel Makefile
    # (`%%` is printf's escape for the pattern rule's `%`).
    check PerfForwardingMakefile.contains(
      "%%: force\\n\\t@$(MAKE) -f Makefile $@\\n")
    resetBuildActionRegistry()
    buildPerfSourcePackage()
    check argvValues().anyIt(it.contains(PerfForwardingMakefile))
    var builds, installs = 0
    for action in makeActions():
      let vars = action.argByName("vars").encodedValues()
      for value in perfMakeVars():
        check value in vars
      let targets = action.argByName("targets").encodedValues()
      if targets.len == 0:
        inc builds
      elif targets == @["install"]:
        inc installs
        check vars.anyIt(it.startsWith("DESTDIR="))
    check builds == 1
    check installs == 1

  test "publishes the perf executable":
    let artifacts = registeredArtifacts("perfSource")
    check artifacts.mapIt(it.artifactName) == @["perf"]
    check artifacts[0].packageName == "perfSource"
    check artifacts[0].kind == dakExecutable
