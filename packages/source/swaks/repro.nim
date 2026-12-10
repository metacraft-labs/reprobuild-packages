## `swaks` from source: Swiss Army Knife for SMTP, one Perl program.
##
## swaks (John Jetmore) is a scriptable, transaction-oriented test tool for
## SMTP, ESMTP and LMTP: it drives one mail transaction against a server,
## a local socket or a piped program and prints the dialogue. It is a
## single Perl program; nothing is compiled.
##
## Built in the cloud sandbox (V2): a path-mode `repro build` on Linux
## x86_64 on 2026-12-10. The installed `swaks` is upstream's file unchanged
## and `swaks --version` reported 20240103.0. In a loopback run it sent a
## message to a local SMTP server, and another through a nullmailer 2.2
## build's `nullmailer-smtpd`, queue and SMTP module to the same server.
##
## ## Source and sha256
##
## swaks 20240103.0 (2024-01-03), upstream's newest release, from its
## download area; `jetmore.org` and `www.jetmore.org` serve the same bytes.
## Upstream publishes no checksum or signature for its tarballs, so the
## sha256 was computed from bytes downloaded for this recipe. It equals the
## hash nixpkgs pins for the same release, and the release tag `v20240103.0`
## in upstream's repository carries the same files.
##
## ## What the build does
##
## The tarball has no build system. The recipe writes a small `Makefile`
## into the extracted tree: `all` renders `swaks.1` from the documentation
## the program carries (POD) with `pod2man`, which comes with `perl`, dated
## by the release so the page does not carry the build's date; `install`
## copies `swaks` to `usr/bin` and the page to `usr/share/man/man1`.
##
## ## Run-time modules
##
## Plain SMTP, LMTP, pipes, UNIX sockets, IPv6 (`IO::Socket::IP`, core since
## perl 5.20) and the `LOGIN`, `PLAIN` and `CRAM-MD5` authentication types
## need only core Perl. The other optional features each need a module that
## is not part of Perl: TLS (`--tls`, STARTTLS) needs `Net::SSLeay`,
## `DIGEST-MD5` needs `Authen::SASL`, NTLM needs `Authen::NTLM` and MX
## lookups need `Net::DNS`. The catalog packages none of these yet, so
## `swaks --support` reports those features as unavailable, and asking for
## one exits with status 10, until they are added.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/sw/swaks/package.nix` (c96e97a94b23) installs the
## same tarball's `swaks` into `bin/` and wraps it with `PERL5LIB` set to
## `NetSSLeay`, `AuthenSASL`, `NetDNS` and `IOSocketINET6`. It exposes no
## override arguments, so there is no option to mirror; the modules are the
## part this recipe cannot follow yet (see above). nixpkgs installs no
## manual page. Spack has no swaks package (spack-packages 6421b5b7866b).
## Upstream's own CPAN `Makefile.PL` asks for perl 5.10.1 or newer, which
## this recipe follows.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  SwaksVersion* = "20240103.0"
  SwaksSourceUrl* =
    "https://www.jetmore.org/john/code/swaks/files/swaks-" & SwaksVersion &
      ".tar.gz"
  SwaksSourceHash* =
    "0e531b4d164058802e7266b14f4dc1897099d096f930820de2f9b5eb08dcdbe8"
  SwaksSourceRepository* = "https://github.com/jetmore/swaks"
  SwaksSourceRevision* = "v" & SwaksVersion
  SwaksReleaseDate* = "2024-01-03"
    ## The release date `swaks.1` carries.
  SwaksNativeBuildDeps* = [
    "make",
    "perl >=5.10",
    "mkdir",
    "cp",
    "chmod",
  ]
  SwaksRuntimeDeps* = [
    "perl >=5.10",
  ]

proc swaksMakefile*(): string =
  ## The `Makefile` the recipe writes beside `swaks`; upstream ships none.
  ## `pod2man` comes with perl. Every recipe line starts with a tab, and
  ## the text holds no single quote, so `swaksSourcePatches` can quote it.
  result = "all: swaks.1\n" &
    "swaks.1: swaks\n" &
    "\tpod2man --section=1 --name=SWAKS --release=\"swaks " & SwaksVersion &
      "\" --date=" & SwaksReleaseDate & " swaks swaks.1\n" &
    "install: all\n" &
    "\tmkdir -p $(DESTDIR)/usr/bin $(DESTDIR)/usr/share/man/man1\n" &
    "\tcp swaks $(DESTDIR)/usr/bin/swaks\n" &
    "\tchmod 0755 $(DESTDIR)/usr/bin/swaks\n" &
    "\tcp swaks.1 $(DESTDIR)/usr/share/man/man1/swaks.1\n" &
    ".PHONY: all install\n"

proc swaksSourcePatches*(): seq[string] =
  ## The shell command that writes `swaksMakefile()` into the extracted
  ## tree before the build copies it.
  @["printf '%s' '" & swaksMakefile() & "' > ./src/Makefile"]

package swaksSource:
  versions:
    "20240103.0":
      sourceRevision = SwaksSourceRevision
      sourceUrl = SwaksSourceUrl
      sourceRepository = SwaksSourceRepository

  fetch:
    url: SwaksSourceUrl
    sha256: SwaksSourceHash
    # The tarball wraps its tree in one `swaks-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## `pod2man` renders the manual page; it comes with perl.
    "perl >=5.10"
    ## What the written `install` target runs.
    "mkdir"
    "cp"
    "chmod"

  config:
    discard

  executable swaks:
    discard

  build:
    setCurrentOwningPackageOverride("swaksSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        skipConfigure = true,
        srcPatches = swaksSourcePatches())
      discard pkg.executable("swaks")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## The interpreter of the program.
    "perl >=5.10"
