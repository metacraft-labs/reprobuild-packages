## ldns built from its upstream release tarball, with `drill`.
##
## ldns is NLnet Labs' DNS library: record parsing and wire format, DNSSEC
## signing and validation, DANE and TSIG. Its `drill` is the `dig`-style
## lookup and DNSSEC chase tool, which is what most users install ldns for.
##
## ## Source and digest
##
## 1.9.2, the current release. The SHA-256 is the one upstream publishes
## beside the tarball (`ldns-1.9.2.tar.gz.sha256`); it matched the bytes
## downloaded on 2026-12-10, and the tarball's PGP signature verified. The
## CVE-2026-10846 patch upstream lists beside the release is already part of
## 1.9.1 and later, so none is applied. Built in the cloud sandbox (V2):
## `repro build --tool-provisioning=path`, then `drill -v`.
##
## ## Configuration
##
## Mirrors nixpkgs' `ldns` (Spack has no ldns package):
##
## * `--with-ssl` names the OpenSSL prefix. ldns' configure looks for
##   `<prefix>/include/openssl/ssl.h` in a list of directories rather than
##   asking pkg-config, so the prefix is read from OpenSSL's pkg-config
##   include path, falling back to `/usr` where that path is the system one.
## * `--disable-gost`, as nixpkgs: GOST needs an OpenSSL engine no catalog
##   OpenSSL ships, and configure otherwise disables it on its own.
## * `--sysconfdir=/etc`, so drill's default trust anchor is
##   `/etc/unbound/root.key`, the file unbound's `unbound-anchor` maintains.
## * `--localstatedir=/var`, the FHS state directory.
## * `--without-pyldns`, `--without-pyldnsx` and `--without-p5-dns-ldns`:
##   no Python or Perl bindings.
## * `--disable-static`, the catalog's convention.
##
## Two configuration values mirror nixpkgs' flags, with its defaults:
## `withDrill` (`--with-drill`, on) and `withExamples` (`--with-examples`,
## on: `ldns-keygen`, `ldns-signzone`, `ldns-verify-zone` and the other
## zone tools). Neither needs a further dependency.
##
## The manual pages are generated from the headers by `doc/doxyparse.pl`,
## which the install target runs with `perl`.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  LdnsVersion* = "1.9.2"
  LdnsSourceUrl* =
    "https://nlnetlabs.nl/downloads/ldns/ldns-" & LdnsVersion & ".tar.gz"
  LdnsSourceHash* =
    "b524fa21994b6e834200ceb8c27f1b84bda5982fe35706f058196c079db94d5d"
  LdnsSourceRepository* = "https://github.com/NLnetLabs/ldns"
  LdnsWithDrillConfigKey* = "package.ldnsSource.withDrill"
  LdnsWithExamplesConfigKey* = "package.ldnsSource.withExamples"
  LdnsOpensslPrefix* =
    "\"$(pkg-config --cflags-only-I openssl | " &
      "sed -n 's|^ *-I\\([^ ]*\\)/include.*|\\1|p' | grep . || echo /usr)\""
    ## A shell word, expanded by the configure step's shell.
  LdnsNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "pkg-config",
    "sed",
    "grep",
    "awk",
    "perl",
  ]
  LdnsBuildDeps* = [
    "openssl >=3.0",
  ]

proc ldnsConfigureOptions*(withDrill: bool = true;
                           withExamples: bool = true): seq[string] =
  result = @[
    "--disable-static",
    "--sysconfdir=/etc",
    "--localstatedir=/var",
    "--with-ssl=" & LdnsOpensslPrefix,
    "--disable-gost",
    "--without-pyldns",
    "--without-pyldnsx",
    "--without-p5-dns-ldns",
  ]
  result.add(if withDrill: "--with-drill" else: "--without-drill")
  result.add(if withExamples: "--with-examples" else: "--without-examples")

package ldnsSource:
  versions:
    "1.9.2":
      sourceRevision = "release-" & LdnsVersion
      sourceUrl = LdnsSourceUrl
      sourceRepository = LdnsSourceRepository

  fetch:
    url: LdnsSourceUrl
    sha256: LdnsSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## Read for OpenSSL's include directory (see `--with-ssl` above).
    "pkg-config"
    "sed"
    "grep"
    "awk"
    ## `make install` generates the library's manual pages with
    ## `doc/doxyparse.pl`.
    "perl"

  buildDeps:
    "openssl >=3.0"

  config:
    withDrill: bool = true
    withExamples: bool = true

  library libLdns:
    ## `libldns.so.3`, its headers under `include/ldns` and `libldns.pc`.
    discard

  executable drill:
    discard

  build:
    setCurrentOwningPackageOverride("ldnsSource")
    try:
      let pkg = autotools_package(srcDir = "./src",
        configureOptions = ldnsConfigureOptions(
          withDrill = readConfigurable[bool](LdnsWithDrillConfigKey),
          withExamples = readConfigurable[bool](LdnsWithExamplesConfigKey)))
      discard pkg.library("libLdns")
      discard pkg.executable("drill")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "openssl >=3.0"
