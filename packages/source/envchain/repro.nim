## envchain, which keeps environment variables such as API keys in the
## desktop secret store and runs a command with them set, from its upstream
## 1.1.0 tag.
##
## Upstream tags releases (v1.1.0 is a signed tag on commit d244e6a) but
## attaches no tarball, so the fetch pins the tagged commit. Its SHA-256 is
## of `git archive --format=tar` of that commit, computed here over objects
## fetched from the upstream repository on 2026-12-10. The same tree
## reproduces two independently recorded digests: Homebrew's SHA-256 of
## GitHub's `v1.1.0` tag tarball (`git archive --prefix=envchain-1.1.0/`
## piped through `gzip -n`), and the NAR hash Nixpkgs records for its
## `fetchFromGitHub` source. License: MIT.
##
## On Linux envchain stores secrets through libsecret, which talks to any
## Secret Service provider on the session D-Bus (gnome-keyring, KeePassXC
## and others); one has to be running when the command is used. It reads
## values with GNU readline. Upstream's Makefile has no configure step:
## it asks `pkg-config` for libsecret-1's flags, links `-lreadline`, and
## appends its warning flags to CFLAGS with `+=`, so the recipe passes no
## CFLAGS on the make command line (that would drop the libsecret flags).
## Its `install` target treats DESTDIR as the prefix (`$(DESTDIR)/bin`),
## so a `repro_install` target appended to the Makefile installs the
## binary under /usr instead. Upstream ships no man page and no tests.
##
## Build dependencies follow Nixpkgs (`pkgs/by-name/en/envchain`):
## libsecret and readline, with pkg-config. glib2 is declared as well
## because envchain_linux.c uses GLib directly, and ncurses because the
## catalog's readline links its terminfo library (Nixpkgs reaches ncurses
## through readline's propagated inputs). Nixpkgs' only other change, the
## `-ltermcap` to `-lncurses` substitution, touches the macOS branch of the
## Makefile and is not needed here. There are no build options to mirror,
## and Spack has no envchain package.
##
## Run without arguments, `envchain` prints `envchain version 1.1.0` and
## its usage, and exits 2.
##
## Not built: in path mode its libraries (libsecret, GLib, readline,
## ncurses) have to come from their own source recipes, and building that
## closure did not fit in the sandbox session.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  EnvchainVersion* = "1.1.0"
  EnvchainTag* = "v" & EnvchainVersion
  EnvchainCommit* = "d244e6a655d9a52d2bc1ea546c6708293816fa0b"
  EnvchainGitUrl* = "https://github.com/sorah/envchain"
  EnvchainArchiveSha256* =
    "fb99158587c8431c8649d42fc3d8cf4b1a2447195adb2bc48e835bf0534bf082"
  EnvchainMakeVars* = [
    "CC=gcc",
  ]
  EnvchainInstallPatch* =
    "printf '\n.PHONY: repro_install\nrepro_install:\n" &
    "\tmkdir -p $(DESTDIR)/usr/bin\n" &
    "\tcp envchain $(DESTDIR)/usr/bin/envchain\n' >> ./src/Makefile"
  EnvchainNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "pkg-config",
  ]
  EnvchainBuildDeps* = [
    "libsecret",
    "glib2",
    "readline",
    "ncurses >=6.0",
  ]

package envchainSource:
  versions:
    "1.1.0":
      sourceRevision = EnvchainTag
      sourceUrl = EnvchainGitUrl
      sourceRepository = EnvchainGitUrl

  fetch:
    gitUrl: EnvchainGitUrl
    gitRevision: EnvchainCommit
    sha256: EnvchainArchiveSha256
    # `git archive` has no top-level directory, so nothing is stripped.
    extractStrip: 0

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The Makefile runs `pkg-config --cflags/--libs libsecret-1`.
    "pkg-config"

  buildDeps:
    ## The Secret Service client library envchain stores values with.
    "libsecret"
    ## envchain_linux.c uses GLib lists, hash tables and GObject directly.
    "glib2"
    ## Reads secret values at the prompt (`readline(": ")`).
    "readline"
    ## The catalog's readline links ncurses' terminfo library.
    "ncurses >=6.0"

  config:
    discard

  executable envchain:
    discard

  build:
    setCurrentOwningPackageOverride("envchainSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @EnvchainMakeVars,
        skipConfigure = true,
        installTarget = "repro_install",
        srcPatches = @[EnvchainInstallPatch],
      )
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libsecret"
    "glib2"
    "readline"
    "ncurses >=6.0"
