## The `jless` from-source recipe and the interface it realizes.
##
## The cases pin the crate, the two dependencies its X11 clipboard brings
## (`python3` for `xcb`'s generated bindings, `libxcb` to link and run),
## the closure, and that the recipe and the interface's release archive
## name the same release and the same command.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ../../interfaces/jless/repro as jlessInterface
import ./repro

proc packageNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name
  hits[0]

suite "jless source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("jlessSource")
    check spec.url ==
      "https://static.crates.io/crates/jless/jless-0.9.0.crate"
    check spec.hashHex == JlessCrateSha256
    check spec.extractStrip == 1

  test "publishes the jless command":
    let artifacts = registeredArtifacts("jlessSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "jless"
    check artifacts[0].kind == dakExecutable

  test "the clipboard's dependencies are declared":
    let native = registeredAuthoredNativeBuildDeps("jlessSource")
    check native.anyIt(it.startsWith("cargo"))
    check native.anyIt(it.startsWith("rustc"))
    check native.anyIt(it.startsWith("gcc"))
    check native.anyIt(it.startsWith("python3"))
    check "libxcb" in registeredBuildDeps("jlessSource")
    check "libxcb" in registeredRuntimeDeps("jlessSource")

  test "the clipboard is not optional, so no dependency is gated":
    let pkg = packageNamed("jlessSource")
    for entry in pkg.nativeBuildDeps & pkg.toolUses & pkg.runtimeDeps:
      check entry.gateVariant.len == 0

suite "jless vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's registry crates":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 81

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "jless"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the crates that need python3 and libxcb are the documented ones":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "xcb" in names
    check "x11-clipboard" in names
    check "clipboard" in names

suite "jless interface":
  test "the release archive is the same release, for Linux x86_64":
    let slices = packageNamed("jless").tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.url ==
      "https://github.com/PaulJuliusMartinez/jless/releases/download/v" &
      JlessVersion & "/jless-v" & JlessVersion & "-x86_64-unknown-linux-gnu.zip"
    check slice.detail.version == JlessVersion
    check slice.packageId == "jless@" & JlessVersion
    check slice.lockIdentity == "tarball:jless@" & JlessVersion &
      ":linux-x86_64:sha256:" & slice.sha256
    check slice.sha256.len == 64

  test "the archive publishes the command the recipe builds":
    let slice = packageNamed("jless").tarballProvisioning[0]
    check slice.archiveType == "zip"
    # `jless` is at the root of the zip.
    check slice.stripComponents == 0
    check slice.executablePath ==
      registeredArtifacts("jlessSource")[0].artifactName
