## Contract test for the from-source `gnomeSettingsDaemonSource` recipe.

import std/unittest

import repro_project_dsl

import ./repro

suite "gnomeSettingsDaemonSource from-source recipe":
  test "pins the gnome-settings-daemon 49.1 release tarball":
    let spec = registeredFetchSpec("gnomeSettingsDaemonSource")
    check spec.packageName == "gnomeSettingsDaemonSource"
    check spec.kind == dfkTarball
    check spec.url == GnomeSettingsDaemonSourceUrl
    check spec.hashAlg == dshaSha256
    check spec.hashHex.len == 64
    check spec.hashHex == GnomeSettingsDaemonSourceHash
    check spec.extractStrip == 1

  test "declares GTK4-era GNOME deps without GTK3":
    for dep in ["gnome-desktop >=44", "gsettings-desktop-schemas >=47",
                "geocode-glib >=3.26.4", "libgweather >=4.4", "geoclue >=2.7",
                "libnotify >=0.8", "upower >=1.90", "gcr >=4.3",
                "colord >=1.4.5", "systemd"]:
      check dep in registeredBuildDeps("gnomeSettingsDaemonSource")
    let arts = registeredArtifacts("gnomeSettingsDaemonSource")
    check arts.len == 1
    check arts[0].artifactName == "gsdPlugins"
    check arts[0].kind == dakFiles
