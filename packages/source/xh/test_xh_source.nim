## The `xh` from-source recipe and the interface it realizes.
##
## The point of these cases is the TLS choice: a default build is rustls
## only and links no OpenSSL, and the `nativeTls` variant is the one way
## OpenSSL, pkg-config and upstream's `native-tls` feature come in,
## together. The rest pins the crate, the closure, and that the recipe and
## the interface's release archive name the same release and command.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ../../interfaces/xh/repro as xhInterface
import ./repro

proc packageNamed(name: string): PackageDef =
  let hits = registeredPackages().filterIt(it.packageName == name)
  doAssert hits.len == 1, "expected exactly one package named " & name
  hits[0]

proc gated(uses: seq[PackageUseDef]): seq[string] =
  ## Each entry as `<constraint> [<variant>=<value>]`, `[=]` when ungated.
  for entry in uses:
    result.add(entry.rawConstraint & " [" & entry.gateVariant & "=" &
      entry.gateValue & "]")

suite "xh source recipe":
  test "pins the crates.io release":
    let spec = registeredFetchSpec("xhSource")
    check spec.url == "https://static.crates.io/crates/xh/xh-0.26.3.crate"
    check spec.hashHex == XhCrateSha256
    check spec.extractStrip == 1

  test "publishes the xh command":
    let artifacts = registeredArtifacts("xhSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "xh"
    check artifacts[0].kind == dakExecutable

  test "nativeTls is a variant and defaults to off":
    # Variants are declared when the build is evaluated, not when this
    # module loads, so the default is pinned in the recipe's own text.
    let recipe = readFile(currentSourcePath.parentDir / "repro.nim")
    check recipe.count("nativeTls: variant bool = false") == 1
    check recipe.count("nativeTls: variant bool") == 1

  test "the default build adds no feature and no OpenSSL environment":
    check xhFeatures(false).len == 0
    check xhEnv(false).len == 0
    check xhFeatures(true) == @["native-tls"]
    check xhEnv(true) == @[("OPENSSL_NO_VENDOR", "1")]

  test "OpenSSL and pkg-config come in only with nativeTls":
    let pkg = packageNamed("xhSource")
    let native = gated(pkg.nativeBuildDeps)
    check "pkg-config [nativeTls=true]" in native
    for entry in native:
      if entry.startsWith("cargo") or entry.startsWith("rustc") or
          entry.startsWith("gcc"):
        check entry.endsWith("[=]")
    for entry in gated(pkg.toolUses) & gated(pkg.runtimeDeps):
      if entry.startsWith("openssl"):
        check entry.endsWith("[nativeTls=true]")
    check gated(pkg.toolUses).anyIt(it.startsWith("openssl"))

  test "needs a C compiler but no cmake, clang or nasm":
    # `aws-lc-sys` and `onig_sys` build their C through the `cc` crate.
    let deps = registeredAuthoredNativeBuildDeps("xhSource")
    check deps.anyIt(it.startsWith("gcc"))
    for absent in ["cmake", "clang", "nasm", "perl", "go "]:
      check not deps.anyIt(it.startsWith(absent))

suite "xh vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's registry crates":
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 373

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "xh"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the C-bearing crates are the documented ones":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "aws-lc-sys" in names
    check "onig_sys" in names
    # In the lockfile, reached only through `native-tls`.
    check "openssl-sys" in names

suite "xh interface":
  test "the release archive is the same release, for Linux x86_64":
    let slices = packageNamed("xh").tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.url == "https://github.com/ducaale/xh/releases/download/v" &
      XhVersion & "/xh-v" & XhVersion & "-x86_64-unknown-linux-musl.tar.gz"
    check slice.detail.version == XhVersion
    check slice.packageId == "xh@" & XhVersion
    check slice.lockIdentity == "tarball:xh@" & XhVersion &
      ":linux-x86_64:sha256:" & slice.sha256
    check slice.sha256.len == 64

  test "the archive publishes the command the recipe builds":
    let slice = packageNamed("xh").tarballProvisioning[0]
    check slice.archiveType == "tar.gz"
    # The binary sits under `xh-v0.26.3-x86_64-unknown-linux-musl/`.
    check slice.stripComponents == 1
    check slice.executablePath ==
      registeredArtifacts("xhSource")[0].artifactName
