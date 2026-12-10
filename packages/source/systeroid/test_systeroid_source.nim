## The `systeroid` from-source recipe, and its agreement with the interface.
##
## The recipe builds the tagged workspace from a `git archive`;
## `packages/interfaces/systeroid` realizes the same package from upstream's
## release archive. These cases pin the source, the two commands both
## realizations publish, the toolchain the recipe declares and the vendored
## closure, so that a version bump on one side alone, a command dropped on
## one side, or a closure that starts compiling C, cannot pass silently.
##
## Built as a provider (`-d:reproProviderMode`, as the test collection
## builds it), the last suite also evaluates the build body: one workspace
## compile, and one install per command after it, each into its own staging
## tree, with no action registered twice.

import std/[algorithm, os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/systeroid/repro as systeroidInterface

when defined(reproProviderMode):
  import repro_core

proc interfaceNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one interface named " & name &
    ", found " & $hits.len
  hits[0]

suite "systeroid source recipe":
  test "fetches the tagged commit as a git archive by its digest":
    let spec = registeredFetchSpec("systeroidSource")
    check spec.kind == dfkGitArchive
    check spec.url == "https://github.com/orhun/systeroid.git"
    check spec.gitRevision == SysteroidCommit
    check spec.gitRevision.len == 40
    check spec.hashHex == SysteroidArchiveSha256
    check spec.hashHex.len == 64
    check SysteroidTreeId.len == 40
    # `git archive` writes the tree at the archive's root.
    check spec.extractStrip == 0

  test "publishes the two commands and nothing else":
    let artifacts = registeredArtifacts("systeroidSource")
    check artifacts.len == 2
    check artifacts.allIt(it.kind == dakExecutable)
    check artifacts.mapIt(it.artifactName).sorted() ==
      @["systeroid", "systeroid-tui"]
    check @SysteroidCommands == @["systeroid", "systeroid-tui"]

  test "declares the Rust toolchain, the linker driver and gzip, nothing else":
    # What the recipe declares; the complete set adds the commands of the
    # generated fetch script.
    let deps = registeredAuthoredNativeBuildDeps("systeroidSource")
    let all = registeredNativeBuildDeps("systeroidSource")
    check deps.len == 4
    check deps.anyIt(it.startsWith("cargo "))
    check deps.anyIt(it.startsWith("rustc "))
    check deps.anyIt(it.startsWith("gcc "))
    # The vendor step's `tar -xzf` execs gzip, and a git-archive fetch,
    # unlike a `.crate` one, does not bring it.
    check "gzip" in deps
    for absent in ["pkg-config", "cmake", "clang", "perl", "nasm",
                   "linux-doc", "libxcb"]:
      check not all.anyIt(it.startsWith(absent))

suite "systeroid interface":
  test "the release archive is the same version and the same commands":
    let slices = interfaceNamed("systeroid").tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.url ==
      "https://github.com/orhun/systeroid/releases/download/v" &
      SysteroidVersion & "/systeroid-" & SysteroidVersion &
      "-x86_64-unknown-linux-musl_all-features.tar.gz"
    check slice.packageId == "systeroid@" & SysteroidVersion
    # A slice without a version is offered only to a `uses` that names no
    # version range.
    check slice.detail.version == SysteroidVersion
    check slice.sha256.len == 64
    check slice.lockIdentity == "tarball:systeroid@" & SysteroidVersion &
      ":linux-x86_64:sha256:" & slice.sha256
    # The archive wraps its payload in `systeroid-<version>/`.
    check slice.archiveType == "tar.gz"
    check slice.stripComponents == 1
    # The same two commands the source recipe publishes.
    check slice.executablePath == SysteroidCommands[0]
    check slice.detail.extraExecutables == @[SysteroidCommands[1]]

suite "systeroid vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # 194 crates.io packages in the workspace's Cargo.lock, besides its
    # three members.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 194

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "no workspace member is in the closure, and none appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.name notin ["systeroid", "systeroid-core", "systeroid-tui"]
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the one C-compiling crate is Haiku's":
    # `cc` is locked for `iana-time-zone-haiku` alone, which only Haiku
    # builds; `pkg-config` is present but its two build scripts return
    # early under the `dlopen` feature.
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "cc" in names
    check "iana-time-zone-haiku" in names
    check "pkg-config" in names

when defined(reproProviderMode):
  proc argValue(action: BuildActionDef; name: string): string =
    for arg in action.call.arguments:
      if arg.name == name:
        return arg.encodedValue
    ""

  suite "systeroid build graph":
    test "one workspace compile feeds one install per command":
      let projectRoot = currentSourcePath.parentDir
      let request = ProviderGraphRequest(kind: prkGraphInvocation,
        providerArtifactId: "test-provider",
        entryPointId: "systeroidSource.root",
        entryPointBodyHash: "test-body", reason: girExplicitUserRequest,
        arguments: projectRoot, namespace: "project")
      let fragment = buildPackageFragment(PackageDef(
        packageName: "systeroidSource",
        sourceFile: projectRoot / "repro.nim"), request,
        proc() = buildSysteroidSourcePackage(), includeDefault = false)
      var ids: seq[string] = @[]
      var compiles, installs: seq[BuildActionDef] = @[]
      for node in fragment.nodes:
        if node.kind != gnkAction: continue
        let action = decodeBuildActionPayload(toBytes(node.payload))
        # The engine refuses a graph in which two actions share an id.
        check action.id notin ids
        ids.add(action.id)
        if action.call.packageName != "cargo": continue
        if action.argValue("root").len > 0:
          installs.add(action)
        elif action.argValue("manifestPath").len > 0:
          compiles.add(action)
      # The whole workspace, compiled once.
      require compiles.len == 1
      check compiles[0].argValue("package").len == 0
      # One install per command, each after that compile, sharing its target
      # directory, into a staging tree of its own.
      require installs.len == 2
      check installs.mapIt(it.argValue("path")).sorted() ==
        @["src" / "systeroid", "src" / "systeroid-tui"]
      for install in installs:
        check compiles[0].id in install.deps
        check install.argValue("targetDir") ==
          compiles[0].argValue("targetDir")
      check installs[0].argValue("root") != installs[1].argValue("root")
