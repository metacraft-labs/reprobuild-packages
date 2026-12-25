import std/[strutils, unittest]
import repro_project_dsl
import repro_dsl_stdlib/adapters/cross_zig
import ./repro

when defined(reproProviderMode):
  import std/os
  import repro_core

  const FormatVars = @["PREFIX=/usr", "HAVE_ZLIB=1", "HAVE_LZMA=0", "HAVE_LZ4=0"]

suite "zstd source format contract":
  test "declares gzip support as a link and runtime dependency":
    check "zlib" in registeredBuildDeps("zstdSource")
    check "zlib" in registeredRuntimeDeps("zstdSource")

  when defined(reproProviderMode):
    proc argValues(action: BuildActionDef; name: string): seq[string] =
      for arg in action.call.arguments:
        if arg.name == name:
          return arg.encodedValue.split("\x1f")

    proc packageActions(target = ""): seq[BuildActionDef] =
      ## The actions the recipe emits, natively or for `target`, which is
      ## assigned the way `repro build --target=` assigns it.
      let saved = getEnv("REPRO_VARIANTS")
      if target.len > 0: putEnv("REPRO_VARIANTS", "targetTriple=" & target)
      else: delEnv("REPRO_VARIANTS")
      defer:
        if saved.len > 0: putEnv("REPRO_VARIANTS", saved)
        else: delEnv("REPRO_VARIANTS")
      let projectRoot = currentSourcePath.parentDir
      let request = ProviderGraphRequest(kind: prkGraphInvocation,
        providerArtifactId: "test-provider", entryPointId: "zstdSource.root",
        entryPointBodyHash: "test-body", reason: girExplicitUserRequest,
        arguments: projectRoot, namespace: "project")
      let fragment = buildPackageFragment(PackageDef(packageName: "zstdSource",
        sourceFile: projectRoot / "repro.nim"), request,
        proc() = buildZstdSourcePackage(), includeDefault = false)
      for node in fragment.nodes:
        if node.kind == gnkAction:
          result.add(decodeBuildActionPayload(toBytes(node.payload)))

    proc isMake(action: BuildActionDef): bool =
      action.call.packageName == "make" and
        action.call.executableName == "makeBin"

    test "make and install explicitly select formats without host detection":
      var builds, installs, mirrors = 0
      for action in packageActions():
        if action.isMake:
          if "install" in action.argValues("targets"): inc installs
          else: inc builds
          for option in FormatVars:
            check option in action.argValues("vars")
          check "zlib" in action.toolIdentityRefs
        if action.id == "install-mirror-zstdSource":
          inc mirrors
          check "zlib" in action.toolIdentityRefs
      check builds == 1
      check installs == 1
      check mirrors == 1

    test "make and install leave the amd64 assembly out for a non-x86-64 target only":
      for (target, extra) in {
          "": newSeq[string](),
          "x86_64-unknown-linux-musl": newSeq[string](),
          "aarch64-unknown-linux-musl": @["ZSTD_NO_ASM=1"],
          "armv7-unknown-linux-musleabihf": @["ZSTD_NO_ASM=1"],
          "armv7-unknown-linux-gnueabihf": @["ZSTD_NO_ASM=1"]}:
        checkpoint("target: " & target)
        var makes = 0
        for action in packageActions(target):
          if not action.isMake: continue
          inc makes
          # The whole list: a native build's make command line is what it
          # was before any target was considered.
          var vars: seq[string]
          for v in action.argValues("vars"):
            if not v.startsWith("DESTDIR="): vars.add(v)
          check vars == FormatVars & extra
        check makes == 2

suite "zstd source: the amd64 assembly file under a target":
  test "left out for every zig target but x86-64, never natively":
    check zstdTargetMakeVars(nil).len == 0
    var kept, dropped = 0
    for t in ZigCrossTargets:
      let vars = zstdTargetMakeVars(crossZigTarget(t.rustTriple))
      if t.rustTriple.startsWith("x86_64-"):
        inc kept
        check vars.len == 0
      else:
        inc dropped
        check vars == @["ZSTD_NO_ASM=1"]
    # Both answers were exercised.
    check kept > 0
    check dropped > 0
