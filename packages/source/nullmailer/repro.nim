## `nullmailer` from source: a relay-only mail transfer agent, with
## SMTP and QMQP delivery and STARTTLS/TLS on GnuTLS.
##
## nullmailer 2.2 (2018-10-12), the newest release upstream publishes at
## untroubled.org. It is a `make dist` tarball: `configure` and the
## `Makefile.in` files are generated already, so the build is a plain
## configure and make of C++ sources.
##
## Not built.
##
## ## Source and sha256
##
## The tarball comes from upstream's `archive/` directory, which keeps every
## release at a stable path; the copy at the top of the download area has
## the same bytes. Upstream publishes no checksum or signature, so the
## sha256 was computed from bytes downloaded for this recipe on 2026-12-10.
## It equals the hash nixpkgs pins for 2.2, and Gentoo's SHA512 and
## BLAKE2B sums for the same file also match.
##
## ## Configure options
##
## * `--sysconfdir=/etc --localstatedir=/var`: the programs read
##   `/etc/nullmailer` and queue mail in `/var/spool/nullmailer`, as on
##   every distribution, instead of under `/usr`.
## * `tls` (configurable, default on): `--enable-tls` builds the `--tls`,
##   `--starttls` and `--x509*` options of the `smtp` protocol module
##   against the sibling `packages/source/gnutls` recipe; off gives
##   `--disable-tls`. configure links `-lgnutls` directly, without
##   pkg-config.
##
## `make install` also creates the queue directories, the `trigger` named
## pipe (with `mkfifo`) and an empty `/etc/nullmailer`. They need the
## `nullmail` owner and mode that only the system that runs nullmailer can
## give them, so the recipe removes `etc/` and `var/` from the install tree
## afterwards, as nixpkgs does. The programs run one another by absolute
## path: `/usr/sbin/nullmailer-queue`, `/usr/sbin/nullmailer-send` and the
## protocol modules in `/usr/libexec/nullmailer`.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/nu/nullmailer/package.nix` (c96e97a94b23) builds the
## same tarball with `gccStdenv`, passes `--sysconfdir=/etc` and
## `--localstatedir=/var`, adds `--enable-tls` with GnuTLS when its
## `tls ? true` override argument is set, installs with `DESTDIR`, and
## removes `var/` and `etc/` afterwards. It applies no patches. `tls` is
## mirrored by the `tls` configurable above, with the same default. Upstream
## fixed two bugs after 2.2 without a release (a mismatched `delete` and a
## crash in `nullmailer-smtpd`); like nixpkgs, this recipe builds the
## release as published. Spack does not package nullmailer (spack-packages
## 6421b5b7866b).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NullmailerVersion* = "2.2"
  NullmailerSourceUrl* =
    "https://untroubled.org/nullmailer/archive/nullmailer-" &
      NullmailerVersion & ".tar.gz"
  NullmailerSourceHash* =
    "9886fa627b7e7e775e2f09fbe789247b1ca304f152da04ff705e50079263a855"
  NullmailerSourceRepository* = "https://github.com/bruceg/nullmailer"
  NullmailerSourceRevision* = NullmailerVersion
    ## Upstream tags releases by bare version.
  NullmailerTlsConfigKey* = "package.nullmailerSource.tls"
    ## The key of the `tls` configurable the `config:` block declares.
  NullmailerNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "coreutils",
  ]
  NullmailerBuildDeps* = [
    "gnutls >=3.7",
  ]
  NullmailerRuntimeDeps* = [
    "gnutls >=3.7",
  ]
  NullmailerPostInstallCommands* = [
    "rm -rf \"$REPRO_AUTOTOOLS_INSTALL_ROOT/etc\" " &
      "\"$REPRO_AUTOTOOLS_INSTALL_ROOT/var\"",
  ]
    ## Drops the spool and configuration directories `make install`
    ## creates; the system that runs nullmailer owns them.

proc nullmailerConfigureOptions*(tls: bool = true): seq[string] =
  ## The configure arguments after `--prefix`, for the `tls` setting.
  result = @[
    "--sysconfdir=/etc",
    "--localstatedir=/var",
  ]
  result.add(if tls: "--enable-tls" else: "--disable-tls")

package nullmailerSource:
  versions:
    "2.2":
      sourceRevision = NullmailerSourceRevision
      sourceUrl = NullmailerSourceUrl
      sourceRepository = NullmailerSourceRepository

  fetch:
    url: NullmailerSourceUrl
    sha256: NullmailerSourceHash
    # The tarball wraps its tree in one `nullmailer-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## nullmailer is C++; g++ comes with the catalog's gcc.
    "gcc >=11"
    ## configure runs a named-pipe check, and `make install` creates the
    ## queue's `trigger` pipe, both with `mkfifo`.
    "coreutils"

  buildDeps:
    ## The `tls` configurable's library; configure links `-lgnutls`.
    "gnutls >=3.7"

  config:
    ## STARTTLS and TLS in the `smtp` module (`--enable-tls`), as nixpkgs'
    ## `tls` override argument.
    tls: bool = true

  executable `nullmailer-inject`:
    ## Reformats a message, adds the missing headers and queues it.
    discard

  executable `nullmailer-smtpd`:
    ## A minimal SMTP server that queues what it receives.
    discard

  executable `nullmailer-dsn`:
    ## Builds a delivery status notification for a failed message.
    discard

  executable mailq:
    ## Lists the queued messages.
    discard

  executable sendmail:
    ## The `sendmail` interface local programs submit mail through.
    discard

  executable `nullmailer-queue`:
    ## Writes one message into the queue and wakes the sender.
    discard

  executable `nullmailer-send`:
    ## The daemon that relays queued messages to the remotes.
    discard

  build:
    setCurrentOwningPackageOverride("nullmailerSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = nullmailerConfigureOptions(
          readConfigurable[bool](NullmailerTlsConfigKey)),
        postInstallCommands = @NullmailerPostInstallCommands)
      discard pkg.executable("nullmailer-inject")
      discard pkg.executable("nullmailer-smtpd")
      discard pkg.executable("nullmailer-dsn")
      discard pkg.executable("mailq")
      # `make install` puts these three in `/usr/sbin`.
      discard pkg.executableAlias("sendmail", "sendmail")
      discard pkg.executableAlias("nullmailer-queue", "nullmailer-queue")
      discard pkg.executableAlias("nullmailer-send", "nullmailer-send")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## libgnutls, when the `tls` configurable is on.
    "gnutls >=3.7"
