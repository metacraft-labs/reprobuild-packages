## dualsensectl, a command-line tool for the PlayStation 5 DualSense
## controller, from its upstream release tag.
##
## It reads the battery and firmware state and sets the lightbar, player
## LEDs, microphone, speaker volume, adaptive triggers and power-off of a
## controller connected over USB or Bluetooth, through the controller's
## hidraw node. It finds the controller and talks to it with hidapi's
## hidraw backend, follows hotplug for its `monitor` command with a libudev
## monitor on input devices, and asks BlueZ over the system D-Bus to power
## off a controller connected over Bluetooth. Using a controller needs
## access to its hidraw node, which udev rules such as the upstream
## game-devices-udev project's PlayStation rules give the user at the
## active seat.
##
## Source: tag `v0.7` (2025-02-08), commit `6fd63887`, the newest release.
## Upstream publishes no release archives or checksums, so the fetch is a
## `git archive` of the commit; the SHA-256 is of that archive as git wrote
## it for this recipe (git 2.43.0 and 2.53.0 write the same bytes), and
## `DualsensectlTreeId` is the tree it holds. Status: not built.
##
## Meson builds and installs the one program. Upstream installs no shell
## completions, so the bash and zsh completion files it ships are added to
## `meson.build` as `install_data`, as nixpkgs installs them in its
## `postInstall`. `main.c` includes `<hidapi/hidapi.h>`, while hidapi's
## pkg-config file names `include/hidapi` itself; the header is found
## through hidapi's include root on the dependency search path (`CPATH`),
## where nixpkgs' compiler wrapper puts every dependency's `include`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DualsensectlVersion* = "0.7"
  DualsensectlCommit* = "6fd638877a276b41a06d20242b371c276aae5cdc"
  DualsensectlSourceRepository* = "https://github.com/nowrep/dualsensectl"
  DualsensectlGitUrl* = "https://github.com/nowrep/dualsensectl.git"
  DualsensectlArchiveSha256* =
    "d9ce7bbe2f77957975554367bb6d69f5cf3aa15aa5524327056f10a81326c6f7"
    ## `git archive --format=tar <commit> | sha256sum`. The bytes depend on
    ## git's tar writer as well as on the tree, so a mismatch after a git
    ## upgrade is checked against the tree first: `git rev-parse
    ## <commit>^{tree}` is `DualsensectlTreeId` whatever git wrote the
    ## archive.
  DualsensectlTreeId* = "48301b75f1c9139a3d8bde8ac82f127f261e2307"
  ## Installs the completion files upstream ships but does not install.
  DualsensectlCompletionsPatch* =
    "printf '%s\\n' " &
      "\"install_data('completion/dualsensectl', install_dir: " &
      "get_option('datadir') / 'bash-completion' / 'completions')\" " &
      "\"install_data('completion/_dualsensectl', install_dir: " &
      "get_option('datadir') / 'zsh' / 'site-functions')\" " &
      ">> src/meson.build"
  DualsensectlNativeBuildDeps* = [
    "meson >=0.58",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
  ]
  DualsensectlBuildDeps* = [
    "libudev",
    "dbus",
    "hidapi",
  ]

package dualsensectlSource:
  versions:
    "0.7":
      sourceRevision = DualsensectlCommit
      sourceUrl = DualsensectlGitUrl
      sourceRepository = DualsensectlSourceRepository

  fetch:
    gitUrl: DualsensectlGitUrl
    gitRevision: DualsensectlCommit
    sha256: DualsensectlArchiveSha256
    # `git archive` has no top-level directory: the tree lands at `src/`.
    extractStrip: 0

  nativeBuildDeps:
    "meson >=0.58"
    "ninja >=1.10"
    "gcc >=11"
    ## libudev, dbus-1 and hidapi-hidraw are found through pkg-config.
    "pkg-config"

  buildDeps:
    ## The `monitor` command's hotplug watch on input devices.
    "libudev"
    ## `dbus-1`, to ask BlueZ to power off a Bluetooth controller.
    "dbus"
    ## `hidapi-hidraw`, the hidraw backend.
    "hidapi"

  config:
    discard

  executable dualsensectl:
    ## `dualsensectl --version` prints `0.7.0`; `dualsensectl -l` lists the
    ## connected controllers.
    discard

  build:
    setCurrentOwningPackageOverride("dualsensectlSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @[],
        srcPatches = @[DualsensectlCompletionsPatch])
      discard pkg.executable("dualsensectl")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libudev"
    "dbus"
    "hidapi"
