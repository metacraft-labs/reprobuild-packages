## The `systemctl-tui` from-source recipe and the interface it realizes.
##
## Release 0.8.0 is a cargo workspace whose text UI depends on a crate
## upstream does not publish, so the recipe fetches the tagged commit as a
## `git archive` and selects the one member it installs. The cases below pin
## that shape, the vendored closure the build compiles offline, and the
## release archive the interface's Linux slice fetches.

import std/[os, sequtils, strutils, unittest]

import repro_project_dsl
import repro_project_dsl/cargo_vendor
import ./repro
import "../../interfaces/systemctl-tui/repro" as systemctlTuiInterface

suite "systemctl-tui source recipe":
  test "pins the v0.8.0 commit as a git archive":
    let spec = registeredFetchSpec("systemctlTuiSource")
    check spec.kind == dfkGitArchive
    check spec.url == SystemctlTuiGitUrl
    check spec.url == "https://github.com/rgwood/systemctl-tui.git"
    check spec.gitRevision == SystemctlTuiCommit
    check spec.gitRevision == "36dac28777c21f031885fb65f62f3fc89f593d7f"
    check spec.hashHex == SystemctlTuiArchiveSha256
    check spec.hashHex ==
      "07a5c5bc9e58fe7f699f0e4329eeb96fb9f51a0715c28b9bf9c6a00a2ab0144d"
    # A git archive has no top-level directory to strip.
    check spec.extractStrip == 0
    # The tree id is git-version independent; the archive hash is not.
    check SystemctlTuiTreeId.len == 40

  test "records the release it realizes":
    let versions = registeredVersions("systemctlTuiSource")
    check versions.len == 1
    check versions[0].version == "0.8.0"
    check versions[0].sourceRevision == "v0.8.0"
    check versions[0].sourceRepository == SystemctlTuiRepository
    check SystemctlTuiVersion == "0.8.0"
    check SystemctlTuiTag == "v" & SystemctlTuiVersion

  test "publishes the single command":
    let artifacts = registeredArtifacts("systemctlTuiSource")
    check artifacts.len == 1
    check artifacts[0].artifactName == "systemctl-tui"
    check artifacts[0].kind == dakExecutable
    check SystemctlTuiMember == "systemctl-tui"

  test "declares the Rust toolchain, the linker driver, git and the crate unpackers, nothing else":
    let deps = registeredAuthoredNativeBuildDeps("systemctlTuiSource")
    check deps == @SystemctlTuiNativeBuildDeps
    check deps.anyIt(it.startsWith("cargo"))
    check deps.anyIt(it.startsWith("rustc"))
    check deps.anyIt(it.startsWith("gcc"))
    check "git" in deps
    # The vendor step runs `tar -xzf` on every `.crate`, and tar execs gzip.
    check "tar" in deps
    check "gzip" in deps
    for absent in ["cmake", "meson", "go", "pkg-config", "perl", "clang"]:
      check not deps.anyIt(it.startsWith(absent))
    # zbus talks D-Bus in pure Rust: no libdbus, no libsystemd.
    check registeredBuildDeps("systemctlTuiSource").len == 0

suite "systemctl-tui vendored closure":
  let manifestPath = currentSourcePath.parentDir / "cargo-vendor.manifest"

  test "every line parses and the count is the lockfile's":
    # 343 lockfile entries: the three workspace members and 340 crates.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.len == 340

  test "every entry is a full crates.io pin":
    let plan = parseVendorManifest(readFile(manifestPath))
    for entry in plan:
      check not entry.isGit
      check entry.url.startsWith("https://static.crates.io/crates/")
      check entry.sha256.len == 64
      check entry.directoryName == entry.name & "-" & entry.version

  test "no workspace member is vendored, and no crate twice":
    let plan = parseVendorManifest(readFile(manifestPath))
    var seen: seq[string] = @[]
    for entry in plan:
      check entry.name notin
        ["systemctl-tui", "systemctl-ui-core", "systemctl-gui"]
      check entry.directoryName notin seen
      seen.add(entry.directoryName)

  test "the D-Bus client is pure Rust and nothing links a system library":
    let names = parseVendorManifest(readFile(manifestPath)).mapIt(it.name)
    check "zbus" in names
    for absent in ["libsystemd-sys", "libdbus-sys", "openssl-sys", "ring"]:
      check absent notin names

  test "the yanked pin-project-lite the lockfile names is the one vendored":
    # The 0.8.0 lockfile pins pin-project-lite 0.2.17, which crates.io has
    # since yanked; `--locked` keeps it, and the static download still
    # serves it.
    let plan = parseVendorManifest(readFile(manifestPath))
    check plan.anyIt(it.name == "pin-project-lite" and it.version == "0.2.17")

suite "systemctl-tui interface":
  proc systemctlTui(): PackageDef =
    let hits = registeredPackages().filterIt(it.packageName == "systemctl-tui")
    doAssert hits.len == 1
    hits[0]

  test "realizes through nixpkgs and upstream's Linux x86_64 archive":
    let pkg = systemctlTui()
    check pkg.nixProvisioning.len == 1
    check pkg.nixProvisioning[0].executablePath == "bin/systemctl-tui"
    check pkg.tarballProvisioning.len == 1
    let slice = pkg.tarballProvisioning[0]
    check slice.url == "https://github.com/rgwood/systemctl-tui/releases/" &
      "download/v0.8.0/systemctl-tui-x86_64-unknown-linux-musl.tar.gz"
    check slice.sha256 ==
      "69e1236a9a5f742fa905338e252e883c8139253ed863aad28dde47446d0bb909"
    check slice.archiveType == "tar.gz"
    # The archive holds the executable at its root.
    check slice.stripComponents == 0
    check slice.executablePath == "systemctl-tui"
    check slice.os == "linux"
    check slice.cpu == "x86_64"
    check slice.packageId == "systemctl-tui@0.8.0"
    check slice.detail.version == "0.8.0"
    check slice.lockIdentity.endsWith(":sha256:" & slice.sha256)

  test "publishes the command the source recipe builds":
    let pkg = systemctlTui()
    check pkg.executables.len == 1
    check pkg.executables[0].binaryName == "systemctl-tui"
