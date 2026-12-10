## GNU Screen from source: the terminal multiplexer, also the usual way to
## attach a serial console (`screen /dev/ttyUSB0 115200`).
##
## Realizes the `screen` interface (`packages/interfaces/screen`).
##
## ## Source and digest
##
## 5.0.3, the latest release on ftp.gnu.org. GNU publishes a detached
## signature (`.sig`), not a checksum file, so the SHA-256 below was computed
## over the release tarball downloaded from the URL in `fetch:` on
## 2026-12-10.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/sc/screen/package.nix`) configures with
## `--enable-telnet --enable-pam` against ncurses, libxcrypt and PAM.
## Spack (`packages/screen/package.py`) uses the configure defaults and the
## same three libraries (PAM on Linux for 5.x). This recipe mirrors Nixpkgs'
## flags and exposes both as `config:` options with the same defaults:
##
## * `pam` (default on): authenticate the lock screen through PAM. Off
##   passes `--disable-pam`, and the lock screen checks the password
##   through `crypt()`; `pam` stays declared, since a dependency list that
##   follows the option needs a solver-stage variant.
## * `telnet` (default on): the built-in telnet client (`screen //telnet`).
##
## Deliberate differences from Nixpkgs:
##
## * No `autoreconf`: the release tarball ships a generated `configure`.
## * No `texinfo`: the info manual is optional in upstream's install rule
##   (`-$(MAKE) screen.info`), so it is skipped when `makeinfo` is absent.
##   The man page is installed either way.
## * No `-D_GNU_SOURCE=1`: Nixpkgs adds it for `mallocmock_reset()` in the
##   test suite, which this recipe does not build; `config.h` already
##   defines `_GNU_SOURCE` for the program itself.
##
## ## Install
##
## Upstream installs `bin/screen-5.0.3` with a `screen` symlink to it, and
## tries to make it setuid root (`chown root && chmod 4755`). A store copy
## must not be setuid, so the mode is reset to 0755 after install; a system
## that wants multi-user sessions grants that through its own activation.
##
## Not built; checked by its contract test only.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ScreenVersion* = "5.0.3"
  ScreenSourceUrl* =
    "https://ftp.gnu.org/gnu/screen/screen-" & ScreenVersion & ".tar.gz"
  ScreenSourceSha256* =
    "941c98ffecdca4bff4bbd1cd6f08fbd18967353affc46521040a999dafbd39a2"
  ScreenPamConfigKey* = "package.screenSource.pam"
    ## The key of the `pam` configurable the `config:` block declares.
  ScreenTelnetConfigKey* = "package.screenSource.telnet"
    ## The key of the `telnet` configurable the `config:` block declares.

func screenConfigureOptions*(pam: bool = true; telnet: bool = true):
    seq[string] =
  ## The configure flags for one choice of the two options. Rendered by a
  ## function so the build and the contract test cannot disagree.
  result = @[
    (if telnet: "--enable-telnet" else: "--disable-telnet"),
    (if pam: "--enable-pam" else: "--disable-pam"),
  ]

proc screenConfigureOptionsRequested*(): seq[string] =
  ## The flags this build asks for, from the two configurables. Read through
  ## the key-only reader, so a misspelt key fails instead of quietly
  ## answering with a default.
  screenConfigureOptions(
    pam = readConfigurable[bool](ScreenPamConfigKey),
    telnet = readConfigurable[bool](ScreenTelnetConfigKey))

package screenSource:
  versions:
    "5.0.3":
      sourceRevision = "v." & ScreenVersion
      sourceUrl = ScreenSourceUrl
      sourceRepository = "https://git.savannah.gnu.org/git/screen.git"

  fetch:
    url: "https://ftp.gnu.org/gnu/screen/screen-5.0.3.tar.gz"
    sha256: "941c98ffecdca4bff4bbd1cd6f08fbd18967353affc46521040a999dafbd39a2"
    extractStrip: 1

  nativeBuildDeps:
    # The generated configure and Makefiles use awk, as Spack declares.
    "awk"
    "make"
    "gcc >=11"

  buildDeps:
    # Terminal capabilities (tgetent and friends).
    "ncurses >=6.0"
    # configure refuses to continue without crypt(), which the lock screen
    # uses when PAM is off.
    "libxcrypt"
    # The lock screen's PAM conversation (`pam` option, on by default).
    "pam"

  config:
    ## Authenticate the lock screen (`C-a x`) through PAM.
    pam: bool = true
    ## Build the telnet client reachable as `screen //telnet host`.
    telnet: bool = true

  executable screen:
    discard

  build:
    setCurrentOwningPackageOverride("screenSource")
    try:
      let pkg = autotools_package(srcDir = "./src",
        configureOptions = screenConfigureOptionsRequested(),
        # Upstream's install rule makes the binary setuid root when it can;
        # a store copy keeps ordinary permissions.
        postInstallCommands = @[
          "chmod 0755 \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin/screen-" &
            ScreenVersion & "\"",
        ])
      discard pkg.executable("screen")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
    "libxcrypt"
    "pam"
