## Contract test for the ``adwaitaFontsSource`` recipe.
##
## It pins the recipe's declared contract, which is reproducible from the
## recipe alone: the exact upstream tarball (URL + SHA-256 + extract shape),
## the version metadata, the meson/ninja tools upstream's install needs, and
## the single ``fonts`` files artifact. Upstream's ``meson.build`` installs
## the six TTF files into ``share/fonts/Adwaita``; the recipe adds no install
## rule of its own. It does not read a built install tree (the suite runs
## from the repository root, so that would depend on host-local build
## output).

import std/[os, strutils, unittest]

import repro_project_dsl

import ./repro

const RecipeSource = staticRead(currentSourcePath().parentDir / "repro.nim")

const
  ExpectedUrl =
    "https://download.gnome.org/sources/adwaita-fonts/51/adwaita-fonts-51.0.tar.xz"
  ExpectedHash =
    "fa104ae2c1b96580d322f563ffe8b2dfca5296b0eca4971efd2d8011405123d2"

suite "Adwaita fonts source recipe":
  test "pins the upstream release tarball":
    let spec = registeredFetchSpec("adwaitaFontsSource")
    check spec.packageName == "adwaitaFontsSource"
    check spec.kind == dfkTarball
    check spec.url == ExpectedUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex == ExpectedHash
    check spec.extractStrip == 1

    let versions = registeredVersions("adwaitaFontsSource")
    check versions.len == 1
    check versions[0].version == "51.0"
    check versions[0].sourceRevision == "51.0"
    check versions[0].sourceUrl == ExpectedUrl
    check versions[0].sourceRepository ==
      "https://gitlab.gnome.org/GNOME/adwaita-fonts"

  test "installs through upstream's meson project, no compiler":
    let deps = registeredAuthoredNativeBuildDeps("adwaitaFontsSource")
    check deps == @["meson >=0.55", "ninja >=1.10", "python3 >=3.10"]
    for dep in deps:
      check not dep.startsWith("gcc")
      check not dep.startsWith("clang")
    check registeredBuildDeps("adwaitaFontsSource").len == 0
    check registeredRuntimeDeps("adwaitaFontsSource").len == 0

  test "declares one fonts artifact":
    let artifacts = registeredArtifacts("adwaitaFontsSource")
    check artifacts.len == 1
    check artifacts[0].packageName == "adwaitaFontsSource"
    check artifacts[0].artifactName == "fonts"
    check artifacts[0].kind == dakFiles

  test "installs the OFL license text beside the fonts":
    # Upstream's meson.build installs only the fonts; the recipe appends one
    # install_data call, once, before `meson setup`.
    check LicenseInstall == "install_data('LICENSE', install_dir: " &
      "join_paths(datadir, 'licenses', 'adwaita-fonts'))"
    check "srcPatches = @[licensePatch]" in RecipeSource
    check ">> src/meson.build" in RecipeSource
    check "[ -n \\\"$found\\\" ] ||" in RecipeSource
