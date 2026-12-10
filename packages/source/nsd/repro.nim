## NSD built from NLnet Labs' release tarball: an authoritative-only DNS
## server, with `nsd-checkconf`, `nsd-checkzone` and `nsd-control`.
##
## ## What the version pins
##
## 4.15.4, the newest release (2026-10-21). Its SHA-256 is the one NLnet Labs
## publishes beside the tarball (`nsd-4.15.4.tar.gz.sha256`); the bytes
## downloaded here hash to the same value, as do Homebrew's and Nixpkgs'
## pins of the same file. Every security advisory published for NSD so far
## is fixed in 4.15.3 or earlier.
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
##   the declared `openssl`'s prefix: the first that holds the header of
##   `DEP_OPENSSL_PREFIX` (an environment arm's, or the target mirror's),
##   the `usr/` of the from-source openssl recipe's install tree
##   (`DEP_OPENSSL_ROOT`), and `/usr`. The engine names the second whenever
##   that recipe exists, built or not, so a build whose OpenSSL comes from
##   elsewhere (a path-mode build) still reaches `/usr`, for which nsd adds
##   no flags and the compiler's own search path decides.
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
## ## Options mirrored from Nixpkgs
##
## `pkgs/by-name/ns/nsd/package.nix` exposes its configure switches as
## options. `NsdOptions` carries the same names, `NsdDefaultOptions`
## Nixpkgs' defaults, and `nsdConfigureOptions` turns each into its switch.
## Two defaults differ, and both would add dependencies outside this
## recipe's scope: Nixpkgs builds with dnstap (fstrm and protobuf-c, which
## the catalog does not carry) and with systemd notification on Linux
## (libsystemd). Its
## `rootServer` and `rrtypes` options are not mirrored: in 4.15.4 the first
## switch does nothing and the second does not exist. Spack has no NSD
## package.
##
## The configure command line is compiled into `nsd -v`, so it includes the
## OpenSSL prefix the build used.
##
## Status: built in the cloud sandbox (V2) on 2026-12-10, with a
## path-mode `repro build` of this recipe. `nsd -v` reported 4.15.4
## with the internal event loop, and `tests/serve_fixture_zone.py` served
## its zone to the q-dns recipe's `q` over UDP and TCP.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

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
    ## The options of Nixpkgs' `nsd`, under the same names.
    bind8Stats*, checking*, ipv6*, minimalResponses*, mmap*, nsec3*,
      ratelimit*, recvmmsg*, zoneStats*, withDnstap*, withSystemd*: bool
    configFile*: string

const
  NsdDefaultOptions* = NsdOptions(
    # Nixpkgs' defaults.
    bind8Stats: false,
    checking: false,
    ipv6: true,
    minimalResponses: true,
    mmap: false,
    nsec3: true,
    ratelimit: false,
    recvmmsg: false,
    zoneStats: false,
    configFile: "/etc/nsd/nsd.conf",
    # Nixpkgs turns both on (see the header).
    withDnstap: false,
    withSystemd: false)

proc switch(enabled: bool; feature: string): string =
  (if enabled: "--enable-" else: "--disable-") & feature

proc nsdConfigureOptions*(options = NsdDefaultOptions): seq[string] =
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
    # Expanded by the shell that runs configure: the first prefix holding
    # OpenSSL's headers, from the environment arm (`DEP_OPENSSL_PREFIX`), the
    # from-source openssl recipe's install tree (`DEP_OPENSSL_ROOT`, set
    # whenever that recipe exists, built or not), then `/usr`.
    "--with-ssl=$(for d in \"${DEP_OPENSSL_PREFIX:-}\" " &
      "\"${DEP_OPENSSL_ROOT:-}/usr\" /usr; do " &
      "test -f \"$d/include/openssl/ssl.h\" && break; done; echo \"$d\")",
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
    switch(options.withDnstap, "dnstap"),
    switch(options.withSystemd, "systemd"),
  ]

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
    discard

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
        configureOptions = nsdConfigureOptions())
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
