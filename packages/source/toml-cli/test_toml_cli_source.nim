## The `toml-cli` from-source recipe.
##
## The package, the crate and the command do not share one name: crates.io
## publishes `toml-cli`, the catalog's interface is `toml-cli`, and the one
## `[[bin]]` the crate builds is `toml`. The first cases pin that, so a
## rename on either side cannot pass silently.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import "../../interfaces/toml-cli/repro" as tomlCliInterface

suite "toml-cli source recipe":
  test "fetches the toml-cli crate and publishes the toml command":
    let spec = registeredFetchSpec("tomlCliSource")
    check spec.url ==
      "https://static.crates.io/crates/toml-cli/toml-cli-0.2.3.crate"
    check spec.hashHex ==
      "9435b954dc227fa797e27b9f37656f03646357025d4514976df1ad81791329e8"
    check spec.hashHex == TomlCliCrateSha256
    check spec.extractStrip == 1

    let artifacts = registeredArtifacts("tomlCliSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "tomlCliSource"
    check artifacts[0].artifactName == "toml"
    check artifacts[0].kind == dakExecutable

  test "pins one version and names the upstream repository":
    let versions = registeredVersions("tomlCliSource")
    check versions.len == 1
    check versions[0].version == TomlCliVersion
    check versions[0].sourceRevision == "v0.2.3"
    check versions[0].sourceRepository ==
      "https://github.com/gnprice/toml-cli.git"

  test "declares the Rust toolchain and the linker only where rustc uses it":
    let deps = registeredNativeBuildDeps("tomlCliSource")
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    when defined(windows):
      check not deps.anyIt(it.startsWith("gcc"))
    else:
      check deps.anyIt(it.startsWith("gcc"))

  test "compiles no C library":
    # The closure is pure Rust; a native library tool appearing here would
    # mean a `*-sys` crate had entered it.
    let deps = registeredNativeBuildDeps("tomlCliSource")
    for absent in ["nasm", "perl", "cmake", "clang", "pkg-config", "pkgconf",
                   "openssl"]:
      check not deps.anyIt(it.startsWith(absent))
    check registeredBuildDeps("tomlCliSource").len == 0

suite "toml-cli vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the locked one":
    # 59: the crates.io entries of the `Cargo.lock` inside the 0.2.3 crate.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 59

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "the crate being built is not in its own closure":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check entry.name != "toml-cli"

  test "no crate appears twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the closure compiles no C":
    # `cc` is present only as `backtrace`'s build dependency (it compiles C
    # on Android alone); no crate that builds or links a C library is.
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "cc" in names
    for sys in ["openssl-sys", "ring", "libz-sys", "libgit2-sys",
                "zstd-sys", "lzma-sys"]:
      check sys notin names

suite "toml-cli interface":
  # Upstream's one release archive, Linux x86_64 only. The slice spells its
  # version, platform and digest several times over (URL, `packageId`,
  # `cpu`/`os`, `lockIdentity`), all typed by hand; these cases hold them to
  # one another and to the version this recipe builds.
  test "one Linux x86_64 slice whose identity agrees with itself":
    discard tomlCliInterface.toml_cli
    let pkgs = registeredPackages().filterIt(it.packageName == "toml-cli")
    check pkgs.len == 1
    let slices = pkgs[0].tarballProvisioning
    check slices.len == 1
    check pkgs[0].nixProvisioning.len == 0
    if slices.len == 1:
      let slice = slices[0]
      check slice.os == "linux"
      check slice.cpu == "x86_64"
      check slice.url == "https://github.com/gnprice/toml-cli/releases/" &
        "download/v0.2.3/toml-0.2.3-x86_64-linux.tar.gz"
      check slice.archiveType == "tar.gz"
      # The archive wraps its files in `toml-0.2.3-x86_64-linux/`.
      check slice.stripComponents == 1
      # The command is `toml`, not the package name.
      check slice.executablePath == "toml"
      check slice.packageId == "toml-cli@" & TomlCliVersion
      check slice.detail.version == TomlCliVersion
      check slice.lockIdentity == "tarball:toml-cli@" & TomlCliVersion &
        ":linux-x86_64:sha256:" & slice.sha256

  test "the interface publishes the command the recipe builds":
    let pkgs = registeredPackages().filterIt(it.packageName == "toml-cli")
    check pkgs.len == 1
    check pkgs[0].executables.len == 1
    if pkgs[0].executables.len == 1:
      check pkgs[0].executables[0].binaryName == "toml"
