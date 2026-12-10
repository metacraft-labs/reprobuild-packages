## sysklogd built from its upstream release tarball.
##
## sysklogd is the BSD-derived system log daemon: `syslogd` with RFC 3164
## and RFC 5424 support, the extended `logger`, and the `libsyslog` client
## library with its headers under `include/syslog` and `libsyslog.pc`.
##
## Digest: the SHA-256 upstream publishes with the release
## (`sysklogd-2.8.0.tar.gz.sha256` on the GitHub release). Buildroot's
## `sysklogd.hash` pins the same value.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`,
## then `syslogd -v` and `logger -v` from the staged tree.
##
## Prior art. nixpkgs (`pkgs/by-name/sy/sysklogd/package.nix`) builds the
## git tag with autoreconf and passes `--sysconfdir=/etc --localstatedir=/var`;
## Spack has no sysklogd package. The release tarball carries a generated
## `configure` and libtool, so this recipe needs no autoreconf. Beyond the
## nixpkgs flags:
##
##   * `--runstatedir=/run` puts the pid file in `/run` instead of the
##     `${localstatedir}/run` fallback, as Alpine and Gentoo do.
##   * `--disable-static` follows the catalog's shared-library convention
##     (Gentoo does the same).
##   * `--with-systemd=/usr/lib/systemd/system` installs upstream's
##     `syslogd.service`. Its `auto` default would ask `pkg-config systemd`
##     for the directory, so the result would depend on the build host.
##
## `logger` is built, as upstream and nixpkgs do. It installs the same
## `/usr/bin/logger` path that util-linux's `logger` does.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SysklogdVersion* = "2.8.0"
  SysklogdSourceRevision* = "v" & SysklogdVersion
  SysklogdSourceUrl* =
    "https://github.com/troglobit/sysklogd/releases/download/" &
      SysklogdSourceRevision & "/sysklogd-" & SysklogdVersion & ".tar.gz"
  SysklogdSourceHash* =
    "67f49c6b2e9d75ce15202db815112719f4af0db8901032f0c3a0cec1b9f65551"
  SysklogdSourceRepository* = "https://github.com/troglobit/sysklogd"
  SysklogdSystemdUnitDir* = "/usr/lib/systemd/system"
  SysklogdConfigureOptions* = [
    "--sysconfdir=/etc",
    "--localstatedir=/var",
    "--runstatedir=/run",
    "--disable-static",
    "--with-systemd=" & SysklogdSystemdUnitDir,
  ]
  SysklogdNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
  ]

package sysklogdSource:
  versions:
    "2.8.0":
      sourceRevision = SysklogdSourceRevision
      sourceUrl = SysklogdSourceUrl
      sourceRepository = SysklogdSourceRepository

  fetch:
    url: SysklogdSourceUrl
    sha256: SysklogdSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The generated `configure` and its libtool script use awk, cmp and
    ## diff.
    "awk"
    "cmp"
    "diff"
    "make"
    "gcc >=11"

  config:
    discard

  executable syslogd:
    ## `/usr/sbin/syslogd`, the daemon. `syslogd -v` prints the version.
    discard

  executable logger:
    ## `/usr/bin/logger`, upstream's logger with RFC 5424 support.
    discard

  library libSyslog:
    ## `libsyslog.so.0`, its headers under `include/syslog` and
    ## `libsyslog.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("sysklogdSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @SysklogdConfigureOptions)
      discard pkg.executable("syslogd")
      discard pkg.executable("logger")
      discard pkg.library("libSyslog")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
