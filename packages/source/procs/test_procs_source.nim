## The `procs` from-source recipe and the interface it realizes.
##
## The cases pin the crate, the `docker` variant (upstream's one cargo
## feature, on by default, adding no dependency to declare), the closure,
## and that the recipe and the interface's release archive name the same
## release and the same command.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ../../interfaces/procs/repro as procsInterface
import ./repro

proc packageNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name
  hits[0]

suite "procs source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("procsSource")
    check spec.url ==
      "https://static.crates.io/crates/procs/procs-0.14.12.crate"
    check spec.hashHex == ProcsCrateSha256
    check spec.extractStrip == 1

  test "publishes the procs command":
    let artifacts = registeredArtifacts("procsSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "procs"
    check artifacts[0].kind == dakExecutable

  test "docker is a variant and defaults to on, as upstream's feature does":
    # Variants are declared when the build is evaluated, not when this
    # module loads, so the default is pinned in the recipe's own text.
    let recipe = readFile(currentSourcePath.parentDir / "repro.nim")
    check recipe.count("docker: variant bool = true") == 1
    check recipe.count("docker: variant bool") == 1

  test "no dependency depends on the variant":
    let pkg = packageNamed("procsSource")
    for entry in pkg.nativeBuildDeps & pkg.toolUses & pkg.runtimeDeps:
      check entry.gateVariant.len == 0

  test "declares the Rust toolchain and the linker driver, nothing else":
    # `bindgen` is in the lockfile for macOS and FreeBSD only.
    let deps = registeredAuthoredNativeBuildDeps("procsSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    for absent in ["clang", "llvm", "python3", "pkg-config", "cmake"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("procsSource").len == 0

suite "procs vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's registry crates":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 301

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "procs"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the docker feature's crates are vendored":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "dockworker" in names
    check "tokio" in names

suite "procs interface":
  test "the release archive is the same release, for Linux x86_64":
    let slices = packageNamed("procs").tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.url == "https://github.com/dalance/procs/releases/download/v" &
      ProcsVersion & "/procs-v" & ProcsVersion & "-x86_64-linux.zip"
    check slice.detail.version == ProcsVersion
    check slice.packageId == "procs@" & ProcsVersion
    check slice.lockIdentity == "tarball:procs@" & ProcsVersion &
      ":linux-x86_64:sha256:" & slice.sha256
    check slice.sha256.len == 64

  test "the archive publishes the command the recipe builds":
    let slice = packageNamed("procs").tarballProvisioning[0]
    check slice.archiveType == "zip"
    # `procs` is at the root of the zip.
    check slice.stripComponents == 0
    check slice.executablePath ==
      registeredArtifacts("procsSource")[0].artifactName
