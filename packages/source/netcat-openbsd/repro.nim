## netcat-openbsd: OpenBSD's `nc`, as Debian ports it to Linux, built from
## Debian's orig tarball and Debian's patch series.
##
## `nc` opens TCP, UDP and Unix-domain connections, listens on them, and
## scans ports, joining them to standard input and output. This is the `nc`
## most scripts and tutorials assume, with Debian's options (`-q`, `-C`,
## `-b`, `-Z`, ...).
##
## Source: `netcat-openbsd_1.239.orig.tar.gz`, Debian's export of OpenBSD's
## `src/usr.bin/nc` at netcat.c revision 1.239, the version in Debian
## unstable and testing. The SHA-256 below is the one published in the
## `Checksums-Sha256` of Debian's `netcat-openbsd_1.239-1.dsc`, and the bytes
## downloaded from the URL match it. The URL is snapshot.debian.org's
## permanent copy of the pool file.
##
## The 16 patches in `patches/` are Debian's `debian/patches` for 1.239-1,
## copied unchanged from `netcat-openbsd_1.239-1.debian.tar.xz` (SHA-256 also
## from the `.dsc`, see `NetcatOpenbsdDebianTarballHash`), with `series` in
## Debian's order. They are BSD-3-Clause, like the rest of Debian's
## packaging. The first two make it build on Linux against libbsd and
## without libtls; the rest are Debian's behaviour changes, which is what
## makes this `netcat-openbsd` rather than plain OpenBSD `nc`. They apply
## with `git apply` and no fuzz, and the contract test pins each file's
## digest.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## on Linux x86_64, against the catalog's libbsd and libmd built from source.
##
## Debian's Makefile has no configure step and no install rule. The recipe
## passes the flags `debian/rules` passes (`CFLAGS` with `DEBIAN_VERSION`,
## so `nc -h` names the Debian patch level) and gives `LIBS` directly,
## which is what `pkg-config --libs libbsd` and Debian's `-lresolv` give, so
## no pkg-config runs. It appends an `install` rule that installs the
## program as `bin/nc`, the name nixpkgs gives it, and its page as `nc.1`.
## Debian installs `nc.openbsd` and points `nc` at it through alternatives
## instead; the catalog has no alternatives system, and `nc` is the name
## callers use.
##
## nixpkgs (`pkgs/by-name/ne/netcat-openbsd`, 1.238-1) builds the salsa tag
## with the whole series applied by quilt, against libbsd, and sets no
## `DEBIAN_VERSION`. Spack has no netcat package. Neither offers options,
## and Debian's patches leave none to make (TLS is compiled out by the
## series), so there is no configuration here either.
##
## libbsd's `libbsd.so` is a linker script that pulls in libmd as needed, so
## the link needs libmd too, as shadow-utils' does.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  NetcatOpenbsdVersion* = "1.239"
  NetcatOpenbsdDebianVersion* = "1.239-1"
  NetcatOpenbsdSnapshotPool* =
    "https://snapshot.debian.org/archive/debian/20261020T082412Z/" &
      "pool/main/n/netcat-openbsd/"
  NetcatOpenbsdSourceUrl* = NetcatOpenbsdSnapshotPool &
    "netcat-openbsd_" & NetcatOpenbsdVersion & ".orig.tar.gz"
  NetcatOpenbsdSourceHash* =
    "8a2e52ea411f68c89952c944c32e4e5efbe901a566fb5fc6bbe92844a49b2a8e"
  ## Where `patches/` comes from; nothing fetches it at build time.
  NetcatOpenbsdDebianTarballUrl* = NetcatOpenbsdSnapshotPool &
    "netcat-openbsd_" & NetcatOpenbsdDebianVersion & ".debian.tar.xz"
  NetcatOpenbsdDebianTarballHash* =
    "c0cd4380d674ef7e4dc96c2b970735b09a5e02741f50be96e6f5a2efc42e3119"
  NetcatOpenbsdSourceRepository* =
    "https://salsa.debian.org/debian/netcat-openbsd"
  ## Debian's `debian/patches/series` for 1.239-1, in order, each with the
  ## SHA-256 of the file in `patches/`.
  NetcatOpenbsdPatches* = [
    ("port-to-linux-with-libbsd.patch",
      "8b8a935d9ebfc552a9de5d31a08640ae68e63978291f4dab0538b4c967ade492"),
    ("build-without-TLS-support.patch",
      "453f2b35b8df49f2ef6dd7e38f2fbacce485a0e40a27283af4b257712269e60b"),
    ("connect-timeout.patch",
      "8a6f84e3dff37c59739637adf307ad66487a209472cece458a976d6615af62fe"),
    ("get-sev-by-name.patch",
      "f5a221b00c2043a9e3ce642971159f07f21f5dcb1a82ee7b430b22362b99ac96"),
    ("send-crlf.patch",
      "7837435bda9da26254bbcee5202b6dd0080381aca2bd4dd7afaa314af87fa433"),
    ("quit-timer.patch",
      "2c54b4f34b8f8c9afb47361bde3d6fced890d704db3d8857555e9ca93e60d48e"),
    ("udp-scan-timeout.patch",
      "81d529c2ecc6051d52ddb42343b273d701604cb1205e3136112009cb6f11628b"),
    ("dccp-support.patch",
      "42516f7faae24cb45b529fbdb79bc7b0d82ec74c912f17b8a9f3acfcf8ad86db"),
    ("broadcast-support.patch",
      "6a3dd6808e49067a6937b3caed70f05f187e8011c6bf7c6f56cd3ef1215eb634"),
    ("serialized-handling-multiple-clients.patch",
      "41b42090d38dc677a271b3eaa277c9439fe68ec3779b644c8d6157c84511175a"),
    ("set-TCP-MD5SIG-correctly-for-client-connections.patch",
      "7a0b3500e7eacda5981d467bf480ceb189ec2808a223c83248b758fb5a6ada13"),
    ("destination-port-list.patch",
      "f32632e4c77fbc7f943f97d8359728104d50ce1341311e157281bc65271d73d7"),
    ("use-flags-to-specify-listen-address.patch",
      "01bcc7d400753e55bb43cd80ffe8d70ebb22fbda1874a5ae0973da6d80acfd49"),
    ("make-getnameinfo-errors-nonfatal-in-report_sock.patch",
      "609740df75332fc361bca02c823c85a79d4a2faee49d6645226f2979c10de9e1"),
    ("abstract-unix-domain-socket.patch",
      "68e6fd7b2d350d95481ae92993a45750b8cff0b67d28706cf2878c76a1d97275"),
    ("misc-failures-and-features.patch",
      "b0a9c993e942dd8c875970bdd63d7522c439477df680fa744d5b859b62b60ecc"),
  ]
  ## Applies `patches/series` in order to the freshly extracted tree, then
  ## appends the install rule. `git apply` stops its repository search at
  ## the recipe directory, so the catalog checkout around it is not taken
  ## for the tree being patched.
  NetcatOpenbsdSourcePatches* = [
    "( root=\"$PWD\"; cd src && while read -r p; do " &
      "GIT_CEILING_DIRECTORIES=\"$root\" " &
      "GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null " &
      "git apply -p1 --whitespace=nowarn \"../patches/$p\" || exit 1; " &
      "done < ../patches/series )",
    "printf '\\ninstall: nc\\n" &
      "\\tmkdir -p $(DESTDIR)$(PREFIX)/bin $(DESTDIR)$(PREFIX)/share/man/man1\\n" &
      "\\tcp nc $(DESTDIR)$(PREFIX)/bin/nc\\n" &
      "\\tcp nc.1 $(DESTDIR)$(PREFIX)/share/man/man1/nc.1\\n' >> src/Makefile",
  ]
  ## GNU make command-line assignments for both the build and the install.
  ## The Makefile assigns `CFLAGS` plainly, so it has to come from here;
  ## the escaped quotes reach the compiler as a C string.
  NetcatOpenbsdMakeVars* = [
    "CFLAGS=-g -O2 -DDEBIAN_VERSION=\\\"" & NetcatOpenbsdDebianVersion & "\\\"",
    "LIBS=-lbsd -lresolv",
    "PREFIX=/usr",
  ]
  NetcatOpenbsdNativeBuildDeps* = [
    "gcc >=11",
    "make",
    "git",
    "cp",
    "mkdir",
    "rm",
  ]
  NetcatOpenbsdBuildDeps* = [
    "libbsd",
    "libmd",
  ]

func netcatOpenbsdSeries*(): string =
  ## The text of `patches/series`: one patch name per line, in order.
  for (name, _) in NetcatOpenbsdPatches:
    result.add(name & "\n")

package netcatOpenbsdSource:
  versions:
    "1.239-1":
      sourceRevision = "debian/" & NetcatOpenbsdDebianVersion
      sourceUrl = NetcatOpenbsdSourceUrl
      sourceRepository = NetcatOpenbsdSourceRepository

  fetch:
    url: NetcatOpenbsdSourceUrl
    sha256: NetcatOpenbsdSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "gcc >=11"
    "make"
    ## Applies Debian's patches.
    "git"
    ## The source copy into the build tree and the install rule.
    "cp"
    "mkdir"
    "rm"

  buildDeps:
    ## `<bsd/stdlib.h>`, `<bsd/string.h>`, `<bsd/readpassphrase.h>` and
    ## `-lbsd`.
    "libbsd"
    ## `libbsd.so` is a linker script with `AS_NEEDED(-lmd)`.
    "libmd"

  config:
    discard

  executable nc:
    ## `nc`, with its `nc.1` page.
    discard

  build:
    setCurrentOwningPackageOverride("netcatOpenbsdSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @NetcatOpenbsdMakeVars,
        skipConfigure = true,
        srcPatches = @NetcatOpenbsdSourcePatches)
      discard pkg.executable("nc")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libbsd"
