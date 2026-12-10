## The `ii` from-source recipe: upstream's release tarball through the
## plain-make shape.
##
## What a bump could break without the recipe failing to compile: the
## digest, which has to stay the one upstream publishes in
## `sha256sums.txt`; the one-directory strip that lands the Makefile at
## `src/`; and the prefix, without which `make install` would write under
## `usr/local` where the staged executable is not looked for.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import ./repro

when defined(reproProviderMode):
  import std/os
  import repro_core

suite "ii source recipe":
  test "pins the suckless release tarball and its published digest":
    let spec = registeredFetchSpec("iiSource")
    check spec.url == "https://dl.suckless.org/tools/ii-2.0.tar.gz"
    check spec.url == IiSourceUrl
    # `ii-2.0.tar.gz` in https://dl.suckless.org/tools/sha256sums.txt.
    check spec.hashHex ==
      "4f67afcd208c07939b88aadbf21497a702ad0a07f9b5a6ce861f9f39ffe5425b"
    check spec.hashHex == IiSourceSha256
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("iiSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "iiSource"
    check artifacts[0].artifactName == "ii"
    check artifacts[0].kind == dakExecutable

  test "declares make and a C compiler, and no configure toolchain":
    let deps = registeredNativeBuildDeps("iiSource")
    check deps.anyIt(it == "make")
    check deps.anyIt(it.startsWith("gcc"))
    check deps.anyIt(it == "sed")
    # The tarball has no configure script and no pkg-config lookups.
    for absent in ["autoconf", "automake", "libtool", "pkg-config", "cmake",
        "meson"]:
      check not deps.anyIt(it.startsWith(absent))

  test "installs under /usr":
    check IiMakeVars == ["PREFIX=/usr"]

  when defined(reproProviderMode):
    proc argValues(action: BuildActionDef; name: string): seq[string] =
      for arg in action.call.arguments:
        if arg.name == name:
          if arg.encodedValue.len > 0:
            return arg.encodedValue.split("\x1f")
          return @[]

    test "both make steps receive the prefix":
      let projectRoot = currentSourcePath.parentDir
      let request = ProviderGraphRequest(kind: prkGraphInvocation,
        providerArtifactId: "test-provider", entryPointId: "iiSource.root",
        entryPointBodyHash: "test-body", reason: girExplicitUserRequest,
        arguments: projectRoot, namespace: "project")
      let fragment = buildPackageFragment(PackageDef(packageName: "iiSource",
        sourceFile: projectRoot / "repro.nim"), request,
        proc() = buildIiSourcePackage(), includeDefault = false)
      var builds, installs = 0
      for node in fragment.nodes:
        if node.kind != gnkAction: continue
        let action = decodeBuildActionPayload(toBytes(node.payload))
        if action.call.packageName != "make" or
            action.call.executableName != "makeBin": continue
        if action.id == "autotools-make-build-iiSource-build":
          inc builds
          check "PREFIX=/usr" in action.argValues("vars")
          check action.argValues("targets").len == 0
        if action.id == "autotools-make-install-iiSource-build":
          inc installs
          check "PREFIX=/usr" in action.argValues("vars")
          check action.argValues("targets") == @["install"]
      check builds == 1
      check installs == 1
