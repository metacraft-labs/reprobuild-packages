## NSD built from NLnet Labs' release tarball: an authoritative-only DNS
## server, with `nsd-checkconf`, `nsd-checkzone` and `nsd-control`.
##
## ## What the version pins
##
## 4.15.4, the newest release (2026-10-21). Its SHA-256 is the one NLnet Labs
## publishes beside the tarball (`nsd-4.15.4.tar.gz.sha256`); the bytes
## downloaded here hash to the same value, as do Homebrew's and Nixpkgs'
## pins of the same file. NLnet Labs also signs the tarball: on 2026-12-13
## `nsd-4.15.4.tar.gz.asc` verified, over the same bytes, as a good
## signature by "NLnet Labs releases signing key G2" (fingerprint
## 2310 1869 0C4D 903E F419 146A A144 323D EAAC DF45, the fingerprint
## https://nlnetlabs.nl/signing-keys/ gives for the key that signs NSD
## tarballs released after 2026-01-01; checked 2026-12-14). Every security
## advisory published for NSD so far is fixed in 4.15.3 or earlier.
##
## ## How it builds
##
## Upstream's configure and Makefile, against OpenSSL (TSIG, NSEC3 hashing,
## DNS over TLS and `nsd-control`'s TLS channel). The tarball ships the
## generated configuration parser, so neither flex nor bison is needed, and
## it bundles simdzone, its zone-file parser, which it links statically.
##
## * `--without-libevent`: NSD's built-in select() loop instead of libevent.
##   It caps the server at 1024 descriptors and drops the Prometheus
##   endpoint, which needs libevent's HTTP server. Without the switch
##   configure looks for libevent in fixed host directories and links
##   whatever it finds there.
## * `--with-ssl`: configure looks for `include/openssl/ssl.h` under fixed
##   directories, not through the compiler's search path, so it is given
##   one prefix: the `usr/` of the from-source openssl recipe's install
##   tree (`sourcePackageInstallRoot("openssl")`, the same directory the
##   engine exports as `DEP_OPENSSL_ROOT`), as the lftp recipe does. The
##   path is fixed when the graph is built, not probed at configure time,
##   so configure compiles against that tree whatever the build host has
##   in `/usr`, and stops ("Cannot find the SSL libraries") if the tree
##   does not hold OpenSSL rather than falling back to the host's. NSD's
##   configure adds `-I` and `-L` for the prefix and no rpath of its own.
##   On the 2026-12-14 build, `ldd` on the built `nsd`, with no library
##   path naming that tree, resolved `libssl.so.3` and `libcrypto.so.3` to
##   the openssl install tree's `usr/lib64` (where that recipe installs its
##   libraries, and which configure picks when `usr/lib` is absent), so the
##   binary loads the libssl and libcrypto it was compiled against.
## * In the source tree (`buildDir = "src"`), as Nixpkgs builds it: the
##   Makefile names `srcdir` but sets no `VPATH`, so from a separate build
##   directory make cannot see the lexer and parser sources the tarball
##   ships, and tries to regenerate them with flex and bison.
## * `pkg-config`: configure stops without one, whichever features are
##   enabled, although with dnstap and systemd off it looks nothing up
##   through it. Nixpkgs lists it in `nativeBuildInputs` as well.
## * Paths are the FHS ones Debian uses: configuration in `/etc/nsd`, state
##   in `/var/lib/nsd`, the pid file in `/run/nsd`. Naming the pid file also
##   removes configure's probe of the build host's `/var/run`.
##
## `make install` also creates the runtime directories under the staging
## root's `run/`, `tmp/` and `var/`, which the install mirror does not
## carry, and installs `etc/nsd/nsd.conf.sample`, which it does; no
## `nsd.conf` is installed. Nixpkgs edits the sample's install line out
## instead, because it installs without a staging root.
##
## ## What a deployment has to provide
##
## The recipe installs no system user, tmpfiles entry or service unit.
##
## * The user `nsd`: configure's default `--with-user`, compiled in as the
##   account NSD drops privileges to after binding its sockets. When that
##   account does not exist, `nsd` stops at start-up ("user 'nsd' does not
##   exist") unless the configuration sets `username:` to an existing user
##   (or to `""`, which keeps the starting user).
## * No chroot is compiled in (configure is not given `--with-chroot`).
##   The installed `nsd.conf.sample` carries `chroot: "/etc/nsd"` commented
##   out; a deployment that enables it must place the zone files, the
##   database and the pid file under `/etc/nsd`.
## * `/var/lib/nsd` and `/run/nsd` writable by that user: the install
##   mirror does not carry the runtime directories `make install` creates.
## * An `nsd.conf`: none is installed, so nothing listens until one is
##   written. NSD is authoritative only and `remote-control` is off by
##   default.

## ## Options mirrored from Nixpkgs
##
## `pkgs/by-name/ns/nsd/package.nix` exposes its configure switches as
## options. This recipe declares the same names as configurables of
## `nsdSource` (`bind8Stats`, `checking`, `ipv6`, `minimalResponses`,
## `mmap`, `nsec3`, `ratelimit`, `recvmmsg`, `zoneStats` and `configFile`)
## with Nixpkgs' defaults; the build reads them (`nsdRequestedOptions`) and
## `nsdConfigureOptions` turns each into its switch. Nixpkgs' `withDnstap`
## and `withSystemd` are not offered: dnstap needs fstrm and protobuf-c,
## which the catalog does not carry, and systemd notification needs
## libsystemd, so both stay disabled (Nixpkgs turns both on). Its
## `rootServer` and `rrtypes` options are not mirrored: in 4.15.4 the first
## switch does nothing and the second does not exist. Spack has no NSD
## package.
##
## The configure command line is compiled into `nsd -v`, so it includes the
## OpenSSL prefix the build used.
##
## Status: built on Linux x86_64 on 2026-12-14 with `repro build
## packages/source/nsd --tool-provisioning=path
## --tool-provisioning-for openssl=from-source` (gcc 15.3), after building
## the catalog's zlib and openssl recipes. `nsd -v` reported 4.15.4, the
## internal event loop, "Linked with OpenSSL 3.5.9" and the openssl
## install tree's `usr` as `--with-ssl`; `ldd` resolved libssl.so.3 and
## libcrypto.so.3 into that tree. `tests/serve_fixture_zone.py` served
## its zone to the q-dns recipe's `q`, which got the fixture's address
## over plain UDP and over TCP.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  NsdVersion* = "4.15.4"
  NsdSourceUrl* = "https://nlnetlabs.nl/downloads/nsd/nsd-" & NsdVersion &
    ".tar.gz"
  NsdSourceHash* =
    "74a095fdb774a157c8aec9009e440fc3d2ba94c4372ae9ed86588c1719d1df2f"

  NsdNativeBuildDeps* = [
    "awk",
    "diff",
    "make",
    "gcc >=11",
    "grep",
    "sed",
    "pkg-config",
  ]
  NsdLibraryDeps* = [
    "openssl",
  ]

type
  NsdOptions* = object
    ## The options of Nixpkgs' `nsd` this recipe can honour, under the same
    ## names. Each is a configurable of `nsdSource` (`config:` below).
    bind8Stats*, checking*, ipv6*, minimalResponses*, mmap*, nsec3*,
      ratelimit*, recvmmsg*, zoneStats*: bool
    configFile*: string

const
  NsdDefaultOptions* = NsdOptions(
    # Nixpkgs' defaults, which are also the configurables' defaults.
    bind8Stats: false,
    checking: false,
    ipv6: true,
    minimalResponses: true,
    mmap: false,
    nsec3: true,
    ratelimit: false,
    recvmmsg: false,
    zoneStats: false,
    configFile: "/etc/nsd/nsd.conf")

  NsdConfigKeyPrefix = "package.nsdSource."
  NsdBind8StatsKey* = NsdConfigKeyPrefix & "bind8Stats"
  NsdCheckingKey* = NsdConfigKeyPrefix & "checking"
  NsdIpv6Key* = NsdConfigKeyPrefix & "ipv6"
  NsdMinimalResponsesKey* = NsdConfigKeyPrefix & "minimalResponses"
  NsdMmapKey* = NsdConfigKeyPrefix & "mmap"
  NsdNsec3Key* = NsdConfigKeyPrefix & "nsec3"
  NsdRatelimitKey* = NsdConfigKeyPrefix & "ratelimit"
  NsdRecvmmsgKey* = NsdConfigKeyPrefix & "recvmmsg"
  NsdZoneStatsKey* = NsdConfigKeyPrefix & "zoneStats"
  NsdConfigFileKey* = NsdConfigKeyPrefix & "configFile"

proc switch(enabled: bool; feature: string): string =
  (if enabled: "--enable-" else: "--disable-") & feature

proc nsdOpensslPrefix*(): string =
  ## The OpenSSL prefix configure is given: the `usr/` of the from-source
  ## openssl recipe's install tree.
  sourcePackageInstallRoot("openssl") & "/usr"

proc nsdConfigureOptions*(options = NsdDefaultOptions;
                          opensslPrefix = nsdOpensslPrefix()): seq[string] =
  ## The configure switches, in addition to the constructor's
  ## `--prefix=/usr`.
  @[
    "--sysconfdir=/etc",
    "--localstatedir=/var",
    "--with-configdir=/etc/nsd",
    "--with-nsd_conf_file=" & options.configFile,
    "--with-zonesdir=/etc/nsd",
    "--with-dbdir=/var/lib/nsd",
    "--with-pidfile=/run/nsd/nsd.pid",
    # The from-source openssl recipe's install tree (see the header).
    "--with-ssl=" & opensslPrefix,
    "--without-libevent",
    switch(options.bind8Stats, "bind8-stats"),
    switch(options.checking, "checking"),
    switch(options.ipv6, "ipv6"),
    switch(options.mmap, "mmap"),
    switch(options.minimalResponses, "minimal-responses"),
    switch(options.nsec3, "nsec3"),
    switch(options.ratelimit, "ratelimit"),
    switch(options.recvmmsg, "recvmmsg"),
    switch(options.zoneStats, "zone-stats"),
    # Off whatever is configured: both need libraries this recipe does
    # not declare (see the header).
    "--disable-dnstap",
    "--disable-systemd",
  ]

proc nsdRequestedOptions*(): NsdOptions =
  ## The options as the package's configurables are currently set.
  NsdOptions(
    bind8Stats: readConfigurable[bool](NsdBind8StatsKey),
    checking: readConfigurable[bool](NsdCheckingKey),
    ipv6: readConfigurable[bool](NsdIpv6Key),
    minimalResponses: readConfigurable[bool](NsdMinimalResponsesKey),
    mmap: readConfigurable[bool](NsdMmapKey),
    nsec3: readConfigurable[bool](NsdNsec3Key),
    ratelimit: readConfigurable[bool](NsdRatelimitKey),
    recvmmsg: readConfigurable[bool](NsdRecvmmsgKey),
    zoneStats: readConfigurable[bool](NsdZoneStatsKey),
    configFile: readConfigurable[string](NsdConfigFileKey))

package nsdSource:
  versions:
    "4.15.4":
      sourceRevision = "NSD_4_15_4_REL"
      sourceUrl = NsdSourceUrl
      sourceRepository = "https://github.com/NLnetLabs/nsd"

  fetch:
    url: NsdSourceUrl
    sha256: NsdSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The tools the constructor's configure step names.
    "awk"
    "diff"
    "make"
    "gcc >=11"
    ## configure's own text processing.
    "grep"
    "sed"
    ## configure stops without it, whatever is enabled.
    "pkg-config"

  buildDeps:
    "openssl"

  config:
    ## Each mirrors the Nixpkgs option of the same name; the defaults are
    ## Nixpkgs' (`NsdDefaultOptions`).
    ## BIND 8 style statistics (`--enable-bind8-stats`).
    bind8Stats: bool = false
    ## Internal consistency checks (`--enable-checking`).
    checking: bool = false
    ## IPv6 sockets (`--enable-ipv6`).
    ipv6: bool = true
    ## Truncate responses to the minimum (`--enable-minimal-responses`).
    minimalResponses: bool = true
    ## Back the zone database with mmap (`--enable-mmap`).
    mmap: bool = false
    ## NSEC3 support (`--enable-nsec3`).
    nsec3: bool = true
    ## Response rate limiting (`--enable-ratelimit`).
    ratelimit: bool = false
    ## Batch receives with recvmmsg (`--enable-recvmmsg`).
    recvmmsg: bool = false
    ## Per-zone statistics (`--enable-zone-stats`).
    zoneStats: bool = false
    ## The configuration file compiled in as the default.
    configFile: string = "/etc/nsd/nsd.conf"

  executable nsd:
    discard

  executable `nsd-checkconf`:
    discard

  executable `nsd-checkzone`:
    discard

  executable `nsd-control`:
    discard

  build:
    setCurrentOwningPackageOverride("nsdSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        configureOptions = nsdConfigureOptions(nsdRequestedOptions()))
      discard pkg.executable("nsd")
      discard pkg.executable("nsd-checkconf")
      discard pkg.executable("nsd-checkzone")
      discard pkg.executable("nsd-control")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## libssl and libcrypto are linked dynamically.
    "openssl"
