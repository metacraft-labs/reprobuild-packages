## logrotate built from its upstream release tarball.
##
## logrotate rotates, compresses, removes and mails log files, driven by
## `/etc/logrotate.conf` and the snippets packages drop into
## `/etc/logrotate.d`.
##
## Digest: computed from the downloaded bytes. Upstream publishes no
## checksum file; its detached PGP signature (`logrotate-3.22.0.tar.xz.asc`)
## verifies those bytes. Arch and Homebrew pin the same SHA-256.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## with popt and libacl from their source recipes, then `logrotate --version`
## and a `logrotate -d` dry run on a test configuration.
##
## Prior art. nixpkgs (`pkgs/by-name/lo/logrotate/package.nix`) builds
## against popt, adds acl under its `aclSupport` option (default on Linux),
## and passes absolute `gzip` and `gunzip` paths. Spack's logrotate depends
## on popt and acl and has no variants. This recipe:
##
##   * mirrors `aclSupport` as the `acl` configurable, on by default, and
##     builds against the catalog's `libacl`. With the option off it passes
##     `--without-acl`; `libacl` stays declared, because dependencies are
##     not conditional.
##   * names the compress, uncompress and mail commands under `/usr/bin`, as
##     Arch does. nixpkgs passes its store paths. Upstream's Linux defaults
##     are under `/bin`, which only exists on a merged-`/usr` system.
##   * passes `--without-selinux`. Left at its `check` default, configure
##     links libselinux whenever the build machine has it.
##   * installs upstream's `examples/logrotate.service` and
##     `examples/logrotate.timer` to `/usr/lib/systemd/system`, and
##     `examples/logrotate.conf` and the `btmp` and `wtmp` snippets to
##     `/etc`, as Fedora does. `make install` installs only the program and
##     its man pages, and the unit reads `/etc/logrotate.conf`.
##
## The release tarball carries a generated `configure`, so this recipe needs
## no autoreconf (nixpkgs builds the git tag). nixpkgs runs the test suite;
## this recipe does not.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LogrotateVersion* = "3.22.0"
  LogrotateSourceRevision* = LogrotateVersion
  LogrotateSourceUrl* =
    "https://github.com/logrotate/logrotate/releases/download/" &
      LogrotateSourceRevision & "/logrotate-" & LogrotateVersion & ".tar.xz"
  LogrotateSourceHash* =
    "42b4080ee99c9fb6a7d12d8e787637d057a635194e25971997eebbe8d5e57618"
  LogrotateSourceRepository* = "https://github.com/logrotate/logrotate"
  LogrotateConfigureOptions* = [
    "--with-compress-command=/usr/bin/gzip",
    "--with-uncompress-command=/usr/bin/gunzip",
    "--with-default-mail-command=/usr/bin/mail",
    "--without-selinux",
  ]
  LogrotateSystemdUnitDir* = "/usr/lib/systemd/system"
  LogrotatePostInstallCommands* = [
    "install -D -m 0644 ./src/examples/logrotate.service " &
      "\"$REPRO_AUTOTOOLS_INSTALL_ROOT" & LogrotateSystemdUnitDir &
      "/logrotate.service\"",
    "install -D -m 0644 ./src/examples/logrotate.timer " &
      "\"$REPRO_AUTOTOOLS_INSTALL_ROOT" & LogrotateSystemdUnitDir &
      "/logrotate.timer\"",
    "install -D -m 0644 ./src/examples/logrotate.conf " &
      "\"$REPRO_AUTOTOOLS_INSTALL_ROOT/etc/logrotate.conf\"",
    "install -D -m 0644 ./src/examples/btmp " &
      "\"$REPRO_AUTOTOOLS_INSTALL_ROOT/etc/logrotate.d/btmp\"",
    "install -D -m 0644 ./src/examples/wtmp " &
      "\"$REPRO_AUTOTOOLS_INSTALL_ROOT/etc/logrotate.d/wtmp\"",
  ]
  LogrotateNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
  ]
  LogrotateBuildDeps* = [
    "popt",
    "libacl",
  ]
  LogrotateRuntimeDeps* = [
    "popt",
    "libacl",
    "gzip",
  ]

const LogrotateAclConfigKey* = "package.logrotateSource.acl"
  ## The key of the ``acl`` configurable the ``config:`` block below
  ## declares.

proc aclRequested*(): bool =
  ## Whether this build keeps ACLs on rotated files: the ``acl``
  ## configurable, ``true`` unless overridden. Read through the key-only
  ## reader, so a misspelt key fails instead of quietly answering with a
  ## default.
  readConfigurable[bool](LogrotateAclConfigKey)

proc logrotateConfigureOptions*(acl: bool): seq[string] =
  ## The configure options after `--prefix=/usr`.
  result = @LogrotateConfigureOptions
  result.add(if acl: "--with-acl" else: "--without-acl")

package logrotateSource:
  versions:
    "3.22.0":
      sourceRevision = LogrotateSourceRevision
      sourceUrl = LogrotateSourceUrl
      sourceRepository = LogrotateSourceRepository

  fetch:
    url: LogrotateSourceUrl
    sha256: LogrotateSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The generated `configure` uses awk, cmp and diff.
    "awk"
    "cmp"
    "diff"
    "make"
    "gcc >=11"

  buildDeps:
    ## Command-line parsing; configure refuses to run without it.
    "popt"
    ## Copies the ACLs of a rotated file to the new one (the `acl`
    ## configurable).
    "libacl"

  config:
    ## Keep the ACLs of rotated files, through libacl. Mirrors nixpkgs'
    ## ``aclSupport`` and its Linux default, on.
    acl: bool = true

  executable logrotate:
    ## `/usr/sbin/logrotate`. `logrotate -d` reports what it would do and
    ## changes nothing.
    discard

  build:
    setCurrentOwningPackageOverride("logrotateSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = logrotateConfigureOptions(aclRequested()),
        postInstallCommands = @LogrotatePostInstallCommands)
      discard pkg.executable("logrotate")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "popt"
    "libacl"
    ## The compress command compiled in for the `compress` directive.
    "gzip"
