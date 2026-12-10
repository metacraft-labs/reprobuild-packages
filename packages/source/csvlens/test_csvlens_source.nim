## The `csvlens` from-source recipe and the release archive its interface
## pins.
##
## The recipe and the interface realize one package at one version, from
## two different upstream artifacts, so a bump that moved one and not the
## other would still compile. The checks below read both back and hold them
## to the same version, and hold the `clipboard` option to the cargo flags
## that keep the command-line front end when the clipboard is off.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import ../../interfaces/csvlens/repro as csvlensInterface

const ClosureCrates = 272

suite "csvlens source recipe":
  test "pins the crates.io release by its registry checksum":
    let spec = registeredFetchSpec("csvlensSource")
    check spec.url ==
      "https://static.crates.io/crates/csvlens/csvlens-0.15.1.crate"
    check spec.hashHex ==
      "9cc0010c301ab6cfe01f79b96dd9f694941822d163849ea6ad680d1276a07bda"
    check spec.extractStrip == 1

  test "publishes the single command":
    let artifacts = registeredArtifacts("csvlensSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "csvlens"
    check artifacts[0].kind == dakExecutable

  test "declares the Rust toolchain and the linker, and no C library":
    let deps = registeredNativeBuildDeps("csvlensSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    # The clipboard backends speak X11 and Wayland in Rust.
    for absent in ["pkg-config", "pkgconf", "wayland", "libxcb", "libx11",
                   "cmake", "clang"]:
      check not deps.anyIt(it.startsWith(absent))

  test "the clipboard option is on by default":
    check csvlensClipboardRequested()

  test "the clipboard on builds upstream's default features":
    check not csvlensNoDefaultFeatures(true)
    check csvlensCargoFeatures(true).len == 0

  test "the clipboard off keeps the command-line front end":
    # `cli` is the other default feature, and the binary needs it.
    check csvlensNoDefaultFeatures(false)
    check csvlensCargoFeatures(false) == @["cli"]

suite "csvlens release archive":
  test "pins upstream's static Linux x86_64 build of the same version":
    let interfaces =
      registeredPackages().filterIt(it.packageName == "csvlens")
    check interfaces.len == 1
    let slices = interfaces[0].tarballProvisioning
    check slices.len == 1
    let slice = slices[0]
    check slice.url == "https://github.com/YS-L/csvlens/releases/download/v" &
      CsvlensVersion & "/csvlens-x86_64-unknown-linux-musl.tar.xz"
    check slice.sha256 ==
      "ab086b420e453618fd1544eb4e09cc98279e8570b739725592feb241cd1bef4b"
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.archiveType == "tar.xz"
    # cargo-dist wraps the payload in `csvlens-<target>/`.
    check slice.stripComponents == 1
    check slice.executablePath == "csvlens"
    check slice.packageId == "csvlens@" & CsvlensVersion
    check slice.detail.version == CsvlensVersion
    check slice.lockIdentity == "tarball:csvlens@" & CsvlensVersion &
      ":linux-x86_64:sha256:" & slice.sha256

suite "csvlens vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # The crates the `.crate`'s own `Cargo.lock` locks, less csvlens itself.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == ClosureCrates

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the package being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.split('/')[^2] != "csvlens"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the clipboard backends are the documented ones":
    # Crate names come from the crates.io URL (`.../crates/<name>/...`): the
    # manifest reader recovers `name` by splitting the directory name at its
    # last `-`, which mis-splits a version whose build metadata carries one
    # (`lz4-sys-1.11.1+lz4-1.10.0`, `jemalloc-sys-0.5.4+5.3.0-patched`).
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(
      it.url.split('/')[^2])
    check "arboard" in names
    check "x11rb" in names
    check "wl-clipboard-rs" in names
    # Locked, but built with no features, so it links nothing.
    check "wayland-sys" in names
