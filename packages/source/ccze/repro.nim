## ccze, the log colouriser, built from the upstream release tarball.
##
## ccze reads log lines on standard input and writes them back coloured by
## what they contain: dates, hosts, addresses, URLs, numbers, process
## names and words such as "error" or "denied". Its plugins recognise the
## formats of syslog, Apache, Squid, Postfix, Exim, vsftpd and others.
## `ccze -A` writes ANSI escape sequences instead of drawing with curses,
## so it can sit in a pipeline such as `tail -f /var/log/syslog | ccze -A`.
##
## Version 0.2.1 (2003-05-13) is upstream's latest and last release. Its
## original host no longer answers. Debian's archive keeps the identical
## tarball as `ccze_0.2.1.orig.tar.gz`, and the URL below fetches that
## copy. Upstream publishes no checksum, so the SHA-256 below was computed
## over bytes downloaded in this session. It matches the SHA-256 in
## Debian's `ccze_0.2.1-8.dsc`, and the same bytes match the SHA-512 and
## BLAKE2b in Gentoo's Manifest and the MD5 in Fedora's `sources` file.
## The source repository is the author's archived git repository, where
## `ccze-0.2.1` tags the release.
##
## Build status: not built.
##
## Prior art: nixpkgs `pkgs/by-name/cc/ccze/package.nix` (0.2.1-8). Spack
## has no ccze package. nixpkgs builds Debian's packaging tree, applies all
## 14 Debian patches (among them a port to PCRE2) and regenerates
## `configure`. This recipe builds the release tarball against PCRE1, the
## library the release was written for, and uses its shipped `configure`.
## It applies only the fixes a current toolchain needs, which Debian,
## Fedora, Gentoo and Arch all apply too:
##
## * `src/Makefile.in` passes `-Wmulticharacter`, which current GCC
##   rejects. The fix drops it, as upstream's own later commit did.
## * configure looks for `error_t` without glibc's `_GNU_SOURCE` and then
##   writes `#define error_t int` into `system.h`, which breaks compiling
##   against glibc's own definition. `ac_cv_type_error_t=yes` records that
##   glibc provides it.
## * The `-a`, `-m` and `-o` options read the global `optarg`, which argp
##   never sets, so they crash. The fix reads argp's `arg` instead, as
##   upstream's later commit does.
##
## Catalog adjustments: the catalog's ncurses is the wide-character build
## with terminfo split out, so configure's `-lncurses` check links
## `-lncursesw -ltinfow` instead. `PCRE_CONFIG` names the catalog's
## `pcre-config`, so configure never runs one from the build machine.
##
## `--with-builtins=all` compiles every plugin into the executable, as
## Fedora builds it. Otherwise ccze loads plugins at run time from a
## directory fixed when it is built, which is outside the package's install
## tree when the package is used from that tree.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

import ../source_recipe_paths

const
  CczeVersion* = "0.2.1"
  CczeSourceUrl* =
    "https://deb.debian.org/debian/pool/main/c/ccze/ccze_" & CczeVersion &
      ".orig.tar.gz"
  CczeSourceHash* =
    "8263a11183fd356a033b6572958d5a6bb56bfd2dba801ed0bff276cfae528aa3"
  CczeSourceRepository* = "https://git.madhouse-project.org/archive/ccze.git"
  CczeNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "awk",
    "cmp",
    "diff",
    "sed",
  ]
  CczeBuildDeps* = [
    "pcre",
    "ncurses >=6.0",
  ]
  CczeFixedConfigureOptions* = [
    "--mandir=/usr/share/man",
    "--sysconfdir=/etc",
    "--with-builtins=all",
    "ac_cv_type_error_t=yes",
  ]
  CczeSourcePatches* = [
    "sed -i 's/ -Wmulticharacter / /' src/src/Makefile.in",
    "sed -i 's/strtok (optarg, \"=\")/strtok (arg, \"=\")/; " &
      "s/subopts = optarg;/subopts = arg;/' src/src/ccze.c",
    "sed -i 's/-lncurses /-lncursesw -ltinfow /' src/configure",
  ]

proc cczeConfigureOptions*(): seq[string] =
  result = @CczeFixedConfigureOptions
  result.add("PCRE_CONFIG=" & sourcePackageInstallRoot("pcre") &
    "/usr/bin/pcre-config")

package cczeSource:
  versions:
    "0.2.1":
      sourceRevision = "ccze-0.2.1"
      sourceUrl = CczeSourceUrl
      sourceRepository = CczeSourceRepository

  fetch:
    url: CczeSourceUrl
    sha256: CczeSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The generated configure and config.status run awk, cmp and diff.
    "awk"
    "cmp"
    "diff"
    ## The source fixes, and the Makefiles' version lookup, run sed.
    "sed"

  buildDeps:
    "pcre"
    "ncurses >=6.0"

  config:
    discard

  executable ccze:
    discard

  executable `ccze-cssdump`:
    discard

  build:
    setCurrentOwningPackageOverride("cczeSource")
    try:
      let pkg = autotools_package(srcDir = "./src", buildDir = "src",
        configureOptions = cczeConfigureOptions(),
        srcPatches = @CczeSourcePatches)
      discard pkg.executable("ccze")
      discard pkg.executable("ccze-cssdump")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "pcre"
    "ncurses >=6.0"
