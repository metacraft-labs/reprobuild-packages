## The Nushell from-source recipe: the crate it fetches, its pinned crate
## closure, the two feature options, and agreement with the interface's
## release archives.

import std/[os, strutils, unittest]

import repro_project_dsl
import ./repro
import ../../interfaces/nushell/repro as nushellInterface

const ManifestPath = currentSourcePath().parentDir / "cargo-vendor.manifest"

suite "nushell source recipe":
  test "pins the nu crate by its crates.io checksum":
    let spec = registeredFetchSpec("nushellSource")
    check spec.url == "https://static.crates.io/crates/nu/nu-0.117.0.crate"
    check spec.hashHex ==
      "136fc734fe97c961c84d1d5b77c629b36a15ca24204b2d62dcd7920ed0d56e29"
    check spec.hashAlg == dshaSha256
    check spec.kind == dfkTarball
    check spec.extractStrip == 1

  test "records the upstream release and repository":
    let vs = registeredVersions("nushellSource")
    check vs.len == 1
    check vs[0].version == "0.117.0"
    check vs[0].sourceRepository == "https://github.com/nushell/nushell.git"

  test "publishes the nu command":
    let arts = registeredArtifacts("nushellSource")
    check arts.len == 1
    check arts[0].packageName == "nushellSource"
    check arts[0].artifactName == "nu"
    check arts[0].kind == dakExecutable

  test "declares the Rust toolchain the crate asks for and a C compiler":
    let deps = registeredNativeBuildDeps("nushellSource")
    check "cargo >=1.97" in deps
    check "rustc >=1.97" in deps
    check "gcc >=11" in deps
    # The from-source-cargo convention declines a recipe that also names a
    # competing driver.
    for dep in deps:
      check not dep.startsWith("go")
      check not dep.startsWith("cmake")
      check not dep.startsWith("meson")
    # Bundled C sources only: no library is linked from the catalog.
    check registeredBuildDeps("nushellSource").len == 0

  test "the vendor manifest pins the crate closure, nu-* crates included":
    let lines = readFile(ManifestPath).strip().splitLines()
    # The tool writes v2; crates.io lines keep v1's three columns, and this
    # closure has no git sources.
    check lines[0] in ["# repro cargo vendor manifest v1",
                       "# repro cargo vendor manifest v2"]
    var crates = 0
    var sawProtocol, sawCommand = false
    for line in lines[1 .. ^1]:
      let fields = line.split('\t')
      check fields.len == 3
      check fields[0].startsWith("https://static.crates.io/crates/")
      check fields[1].len == 64
      inc crates
      if fields[2] == "nu-protocol-" & repro.NushellVersion: sawProtocol = true
      if fields[2] == "nu-command-" & repro.NushellVersion: sawCommand = true
    # `nu` itself is the fetched source, not a vendored crate.
    check crates > 700
    check sawProtocol
    check sawCommand

  test "defaults match Nixpkgs: the default features and nothing more":
    check NushellDefaultFeaturesConfigKey in registeredConfigKeys()
    check NushellAdditionalFeaturesConfigKey in registeredConfigKeys()
    check nushellDefaultFeaturesRequested()
    check nushellFeaturesRequested().len == 0

  test "additional features are parsed, de-duplicated and checked":
    check nushellFeatures(" system-clipboard, ,system-clipboard") ==
      @["system-clipboard"]
    check nushellFeatures("lsp,full") == @["lsp", "full"]
    expect ValueError:
      discard nushellFeatures("native-tls")
    expect ValueError:
      discard nushellFeatures("static-link-openssl")
    expect ValueError:
      discard nushellFeatures("no-such-feature")
    setConfigurable[string](NushellAdditionalFeaturesConfigKey,
      "system-clipboard")
    setConfigurable[bool](NushellDefaultFeaturesConfigKey, false)
    try:
      check nushellFeaturesRequested() == @["system-clipboard"]
      check not nushellDefaultFeaturesRequested()
    finally:
      resetConfigurable(NushellAdditionalFeaturesConfigKey)
      resetConfigurable(NushellDefaultFeaturesConfigKey)

  test "realizes the same version the release archives pin":
    check repro.NushellVersion == nushellInterface.NushellVersion
