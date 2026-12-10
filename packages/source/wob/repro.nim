## wob, the Wayland overlay bar for volume and brightness, from its signed
## upstream release asset.
##
## wob reads percentages from a pipe or socket and draws a bar on the
## `wlr-layer-shell` overlay, the usual volume/brightness indicator in Sway
## and other wlroots configurations.
##
## The fetch pins `wob-0.16.tar.gz` from the 0.16 GitHub release (signed by
## upstream; the `.sig` sits beside it). Its SHA-256 was computed over bytes
## taken from openSUSE Tumbleweed's source package, which ships the release
## asset with its signature: the signature verifies against upstream's key
## 5C6DA024DDE27178073EA103F4B432D5D67990E3, and Arch's recorded SHA-256 for
## the same URL matches.
##
## Build status: not built.
##
## Meson build. nixpkgs (pkgs/by-name/wo/wob) builds with meson, ninja,
## pkg-config, scdoc and wayland-scanner natively, inih, Wayland,
## wayland-protocols, cmocka and (on Linux) libseccomp as libraries, and
## `-Dseccomp=enabled`. This recipe keeps the libraries and the seccomp
## sandbox and differs where the catalog has no package: the man pages
## (`man-pages`, needs scdoc) and the unit tests (`tests`, needs cmocka) are
## disabled. The systemd user units are disabled as Alpine and Void do, since
## the package does not own a service manager.
##
## The `seccomp` configurable mirrors nixpkgs' Linux default (on). Off, wob
## uses its portable `pledge` fallback and does not link libseccomp. The
## dependency lists below are static, so libseccomp stays declared (and
## provisioned) either way; only the link follows the option.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  WobVersion* = "0.16"
  WobSourceUrl* =
    "https://github.com/francma/wob/releases/download/" & WobVersion &
      "/wob-" & WobVersion & ".tar.gz"
  WobSourceHash* =
    "14ef5159b146647bba8f27dab499375e219cc4d2a11c5dd1e656aa5908a0e5a2"
  WobSourceRepository* = "https://github.com/francma/wob"
  WobSeccompConfigKey* = "package.wobSource.seccomp"
    ## The key of the `seccomp` configurable the `config:` block declares.
  WobNativeBuildDeps* = [
    "meson >=0.60",
    "ninja >=1.10",
    "python3",
    "gcc >=11",
    "pkg-config",
    "wayland-scanner",
  ]
  WobBuildDeps* = [
    "wayland",
    "wayland-protocols >=1.31",
    "inih",
    "libseccomp",
  ]

func wobConfigureOptions*(withSeccomp: bool = true): seq[string] =
  ## The Meson options for a build with or without the seccomp sandbox.
  @[
    "man-pages=disabled",
    "tests=disabled",
    "systemd-unit-files=disabled",
    "seccomp=" & (if withSeccomp: "enabled" else: "disabled"),
  ]

proc wobSeccompRequested*(): bool =
  ## The `seccomp` configurable, `true` unless overridden.
  readConfigurable[bool](WobSeccompConfigKey)

package wobSource:
  versions:
    "0.16":
      sourceRevision = WobVersion
      sourceUrl = WobSourceUrl
      sourceRepository = WobSourceRepository

  fetch:
    url: WobSourceUrl
    sha256: WobSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "meson >=0.60"
    "ninja >=1.10"
    ## Meson is a Python program; its tarball realization runs
    ## `meson.py` through the `python3` on PATH, and setup fails with exit
    ## 127 without one.
    "python3"
    "gcc >=11"
    ## wayland-client, wayland-protocols, inih and libseccomp are found
    ## through pkg-config.
    "pkg-config"
    ## Generates the xdg-output and wlr-layer-shell protocol glue.
    "wayland-scanner"

  buildDeps:
    "wayland"
    "wayland-protocols >=1.31"
    ## Parses `wob.ini`.
    "inih"
    ## The seccomp sandbox. Declared even with the `seccomp` configurable
    ## off, when the build does not link it.
    "libseccomp"

  config:
    ## Sandbox wob with seccomp (Linux). Off, the build uses the `pledge`
    ## fallback instead.
    seccomp: bool = true

  executable wob:
    ## `bin/wob`.
    discard

  build:
    setCurrentOwningPackageOverride("wobSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = wobConfigureOptions(wobSeccompRequested()),
        wrapMode = "nofallback")
      discard pkg.executable("wob")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "wayland"
    "inih"
    "libseccomp"
