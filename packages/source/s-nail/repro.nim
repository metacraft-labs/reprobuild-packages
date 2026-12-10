## `s-nail` from source: the maintained BSD Mail and POSIX `mailx` mail
## user agent, with TLS on OpenSSL and a line editor on terminfo.
##
## S-nail 14.9.25 (2024-06-27), the newest stable release (14.10 is still
## an alpha), from upstream's download area at sdaoden.eu. S-nail has no
## `configure` script: `make config` probes the system with
## `mk/make-config.sh`, `make build` compiles, and `make install` installs
## below `DESTDIR`.
##
## Not built.
##
## ## Source and sha256
##
## The sha256 equals the `SHA2-256` sum upstream publishes for this
## tarball in its release announcement (`s-nail-14.9.25.txt` beside the
## tarball). It was also recomputed from bytes downloaded for this recipe
## on 2026-12-10, and the detached OpenPGP signature beside the tarball
## verifies with upstream's signing key.
##
## ## What the build does
##
## The recipe copies the tree into the build directory and runs `make`
## there, then `make install`, both with the settings below on the command
## line. Three edits to the copied scripts adapt them to the catalog:
##
## * The default `make` target becomes `config` then `build` (upstream's
##   `all`), so the one `make` the build runs also configures. Without a
##   configuration, upstream's `build` prints a notice and succeeds while
##   building nothing.
## * The terminfo probe also tries `-ltinfow`. The catalog's ncurses is the
##   wide-character build with terminfo split out (`libtinfow`), a name the
##   probe does not know; it tries `-ltinfo`, `-lcurses` and `-lcursesw`.
## * The compiler flags gain `-O2`; see `OPT_AUTOCC` below.
##
## ## Settings
##
## * `VAL_PREFIX=/usr`, `VAL_SYSCONFDIR=/etc`, `VAL_MAIL=/var/mail`,
##   `VAL_MTA=/usr/sbin/sendmail`: the usual paths of a Linux system; the
##   program, its manual page and `/etc/s-nail.rc` keep upstream's `s-nail`
##   name.
## * `OPT_AUTOCC=no`: in its default mode the configuration discards the
##   environment's `CFLAGS` and `LDFLAGS` and turns every directory of
##   `LD_LIBRARY_PATH` into a run path of the executable, which in a build
##   would be the build machine's library directories. With `no` it uses
##   the environment's flags as given, as Arch builds it; `-O2` is added
##   because upstream's own flag detection no longer runs.
## * `OPT_TLS=require` (OpenSSL, linked as `-lssl -lcrypto`), `OPT_MLE=require`
##   (the line editor), `OPT_TERMCAP=require` with
##   `OPT_TERMCAP_VIA_TERMINFO=require` (ncurses' terminfo), and
##   `OPT_ICONV=require` with `VAL_ICONV=libc` (the C library's iconv):
##   `require` makes the configuration fail instead of quietly building
##   without a feature whose library it cannot find.
## * `OPT_DOTLOCK=no`: the privileged dot-lock helper would be a setuid-root
##   program, which an unprivileged install cannot create.
## * `OPT_IDNA=no`, `OPT_GSSAPI=no`: the catalog packages neither libidn2
##   nor a GSS-API library.
## * `OPT_USE_PKGSYS=no`: do not add the paths of BSD package systems.
## * `OPT_ALWAYS_UNICODE_LOCALE=no`: keep upstream's locale handling.
## * `strip=true`: `make install` does not strip the executable.
##
## ## Prior art
##
## Neither nixpkgs (c96e97a94b23) nor Spack (spack-packages 6421b5b7866b)
## packages S-nail, so there are no override arguments or variants to
## mirror. The settings follow the distributions that do:
## Arch's `s-nail` PKGBUILD (`gitlab.archlinux.org/archlinux/packaging/
## packages/s-nail` at 841c9b829743), Alpine's `community/s-nail` APKBUILD
## (aports 65982e4a3086) and Debian's `s-nail` source package
## (`salsa.debian.org/debian/s-nail` at cf60d06cf380). Arch also uses
## `OPT_AUTOCC=0` and renames the program `mail`; Debian keeps the upstream
## mode, adds hardening flags through `EXTRA_CFLAGS`, and sets the same
## `VAL_MAIL` and `VAL_MTA`. All three build with OpenSSL and terminfo.
## Their patches are not needed here: Arch's and Debian's backport an
## OpenSSL 4 fix, and the catalog's OpenSSL is 3.x.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SNailVersion* = "14.9.25"
  SNailReleaseDate* = "2024-06-27"
  SNailSourceUrl* =
    "https://ftp.sdaoden.eu/s-nail-" & SNailVersion & ".tar.xz"
  SNailSourceHash* =
    "20ff055be9829b69d46ebc400dfe516a40d287d7ce810c74355d6bdc1a28d8a9"
  SNailSourceRepository* = "https://git.sdaoden.eu/scm/s-nail.git"
  SNailSourceRevision* = "v" & SNailVersion
  SNailNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "awk",
    "sed",
    "grep",
    "coreutils",
    "diff",
  ]
  SNailBuildDeps* = [
    "openssl >=3.0",
    "ncurses >=6.0",
  ]
  SNailRuntimeDeps* = [
    "openssl >=3.0",
    "ncurses >=6.0",
  ]
  SNailMakeSettings* = [
    "VAL_PREFIX=/usr",
    "VAL_SYSCONFDIR=/etc",
    "VAL_MAIL=/var/mail",
    "VAL_MTA=/usr/sbin/sendmail",
    "OPT_AUTOCC=no",
    "OPT_TLS=require",
    "OPT_MLE=require",
    "OPT_TERMCAP=require",
    "OPT_TERMCAP_VIA_TERMINFO=require",
    "OPT_ICONV=require",
    "VAL_ICONV=libc",
    "OPT_DOTLOCK=no",
    "OPT_IDNA=no",
    "OPT_GSSAPI=no",
    "OPT_USE_PKGSYS=no",
    "OPT_ALWAYS_UNICODE_LOCALE=no",
    "strip=true",
  ]
    ## The `make` command-line settings of both the build and the install.
  SNailSourcePatches* = [
    "sed -i 's/^ohno: build$/ohno: config .WAIT build/' ./src/makefile",
    "grep -q -- '__terminfolib -ltinfow' ./src/mk/make-config.sh || " &
      "sed -i 's/__terminfolib -ltinfo -ltinfo ||/" &
      "__terminfolib -ltinfow -ltinfow || __terminfolib -ltinfo -ltinfo ||/' " &
      "./src/mk/make-config.sh",
    "sed -i 's/CFLAGS=\"$(CFLAGS)\" LDFLAGS=/" &
      "CFLAGS=\"-O2 $(CFLAGS)\" LDFLAGS=/' ./src/makefile",
  ]
    ## The edits to the extracted tree described in the header; each one
    ## leaves an already edited tree unchanged.

package sNailSource:
  versions:
    "14.9.25":
      sourceRevision = SNailSourceRevision
      sourceUrl = SNailSourceUrl
      sourceRepository = SNailSourceRepository

  fetch:
    url: SNailSourceUrl
    sha256: SNailSourceHash
    # The tarball wraps its tree in one `s-nail-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## `mk/make-config.sh` stops when one of the tools it uses is missing:
    ## awk, sed, grep, coreutils' programs, and `cmp` from diffutils.
    "awk"
    "sed"
    "grep"
    "coreutils"
    "diff"

  buildDeps:
    ## TLS; the configuration links `-lssl -lcrypto` directly.
    "openssl >=3.0"
    ## The line editor's terminal queries, through `libtinfow`.
    "ncurses >=6.0"

  config:
    discard

  executable `s-nail`:
    discard

  build:
    setCurrentOwningPackageOverride("sNailSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        configureOptions = @SNailMakeSettings,
        srcPatches = @SNailSourcePatches)
      discard pkg.executable("s-nail")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "openssl >=3.0"
    "ncurses >=6.0"
