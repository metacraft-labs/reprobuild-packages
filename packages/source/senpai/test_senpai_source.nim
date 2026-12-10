## The `senpai` from-source recipe.
##
## What a bump could break while the recipe still compiles: the tag keeps
## its `v` in the archive URL but not in the stamped version, the module
## path in the `-X` flag is the sourcehut one (`git.sr.ht/~delthas/senpai`),
## and the command is built from `./cmd/senpai`, not from the module root.

import std/[sequtils, strutils, unittest]

import repro_project_dsl
import ./repro

when defined(reproProviderMode):
  import std/os
  import repro_core

suite "senpai source recipe":
  test "pins the sourcehut tag archive":
    let spec = registeredFetchSpec("senpaiSource")
    check spec.url ==
      "https://git.sr.ht/~delthas/senpai/archive/v0.5.0.tar.gz"
    check spec.url == SenpaiSourceUrl
    check spec.hashHex ==
      "1793259dca5321f1365cae9d24316d5d4cd01df648d895eaa03eacb49f433db8"
    check spec.hashHex == SenpaiSourceSha256
    # One `senpai-v0.5.0/` directory wraps the tree.
    check spec.extractStrip == 1

  test "stamps the release into the module's version variable":
    check SenpaiLdflags ==
      "-X git.sr.ht/~delthas/senpai.version=0.5.0"
    # The stamped version has no `v`: `senpai -version` prints it verbatim.
    check not SenpaiLdflags.endsWith("=v" & SenpaiVersion)

  test "publishes the single command":
    let artifacts = registeredArtifacts("senpaiSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "senpaiSource"
    check artifacts[0].artifactName == "senpai"
    check artifacts[0].kind == dakExecutable

  test "declares go and nothing else":
    let deps = registeredNativeBuildDeps("senpaiSource")
    check deps.anyIt(it.startsWith("go"))
    for absent in ["gcc", "clang", "cargo", "cmake", "meson", "make",
        "scdoc"]:
      check not deps.anyIt(it.startsWith(absent))

  when defined(reproProviderMode):
    test "builds the command package with the stamp and without cgo":
      let projectRoot = currentSourcePath.parentDir
      let request = ProviderGraphRequest(kind: prkGraphInvocation,
        providerArtifactId: "test-provider",
        entryPointId: "senpaiSource.root",
        entryPointBodyHash: "test-body", reason: girExplicitUserRequest,
        arguments: projectRoot, namespace: "project")
      let fragment = buildPackageFragment(PackageDef(
        packageName: "senpaiSource", sourceFile: projectRoot / "repro.nim"),
        request, proc() = buildSenpaiSourcePackage(), includeDefault = false)
      var sawBuild = false
      for node in fragment.nodes:
        if node.kind != gnkAction: continue
        let action = decodeBuildActionPayload(toBytes(node.payload))
        let script = action.call.arguments.mapIt(it.encodedValue).join(" ")
        if "go build" in script:
          sawBuild = true
          check "./cmd/senpai" in script
          check "git.sr.ht/~delthas/senpai.version=0.5.0" in script
          check "CGO_ENABLED=0" in script
      check sawBuild
