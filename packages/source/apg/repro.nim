## apg, the Automated Password Generator, from upstream's 2.2.3 release
## with Debian's fixes.
##
## 2.2.3 (2003) is upstream's last stable release; the only later tarball,
## 2.3.0b, is a beta. Upstream's download site no longer resolves, so the
## fetch uses Fedora's lookaside cache, which serves the original
## `apg-2.2.3.tar.gz` under a path keyed by its MD5. The SHA-256 below was
## computed over the bytes downloaded on 2026-12-10; it and the size
## (108186 bytes) equal what OpenBSD's ports tree records for the original
## distfile (security/apg/distinfo). License: BSD-3-Clause; sha/sha.c and
## cast/cast.c are in the public domain.
##
## The build drives upstream's plain Makefile, whose default `standalone`
## target builds `apg` and `apgbfm`. `apgd`, the RFC 972 network password
## service, is not built: Debian leaves it out too, because it sends
## passwords over the network in clear text. Upstream's `install` target is
## not used either: it installs with `-o root`, and as an unprivileged user
## install-sh then skips the binaries while still exiting 0. A
## `repro_install` target appended to the Makefile installs the two
## commands and their man pages under /usr instead.
##
## The source carries the code fixes from Debian's patch series for 2.2.3
## (apg 2.2.3.dfsg.1-8), applied with sed:
## - 337116-saltbuffer: `crypt_passstring` (`-y`) generates a 10-character
##   salt plus its terminator into a 10-byte buffer; the buffer becomes
##   11 bytes.
## - 412618-preliminary: the SHA-1 code's 32-bit word types are
##   `unsigned long`, 64 bits wide on LP64, which breaks SHA-1 there; they
##   become `u_int32_t`.
## - 759477-dictionary-parsing: with `-r`, a dictionary line that starts
##   with whitespace made apg compare and later free a pointer into its
##   line buffer; the comparison now uses the token.
## As Debian's Makefile patch does, the build selects the SHA-1 X9.17
## random generator (`USE_SHA=APG_USE_SHA`) instead of the CAST one, whose
## `u32` is 64 bits wide on LP64 too, and compiles with -O2 (upstream's
## FLAGS is only -Wall; the Debian and Nixpkgs builds both use -O2).
## Debian's remaining patches change the man pages, the PHP front end and
## spelling, and read /dev/random without stdio buffering (320307), which
## only matters on kernels whose /dev/random blocks; they are not applied.
##
## Nixpkgs (`pkgs/by-name/ap/apg`) builds an untagged 2015 snapshot of the
## wilx/apg fork with autotools and OpenSSL, and installs apg, apgd and
## apgbfm without man pages. The fork has never published a release, so
## this recipe follows upstream's latest release with Debian's fixes.
## Spack has no apg package, and the 2.2.3 Makefile has no build options
## besides the ones above.
##
## Built in the cloud sandbox (V2): a path-mode build with libxcrypt built
## from its recipe. `apg`, `apgbfm` and `apg -r` with a dictionary line that
## starts with whitespace ran. `apg -y` crashed: it salts crypt() for
## traditional DES, which the catalog's libxcrypt leaves out (it enables only
## the strong hashes), and apg uses crypt()'s NULL result unchecked. Built
## outside repro against the host's libxcrypt, which has DES, `apg -y` ran.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  ApgVersion* = "2.2.3"
  ApgSourceUrl* =
    "https://src.fedoraproject.org/repo/pkgs/apg/apg-2.2.3.tar.gz/" &
      "3b3fc4f11e90635519fe627c1137c9ac/apg-2.2.3.tar.gz"
  ApgSourceSha256* =
    "69c9facde63958ad0a7630055f34d753901733d55ee759d08845a4eda2ba7dba"
  ApgSourceRepository* = "https://github.com/wilx/apg"
  ApgMakeVars* = [
    "FLAGS=-Wall -O2",
    "USE_SHA=APG_USE_SHA",
  ]
  ApgSourcePatches* = [
    # Debian 337116-saltbuffer.
    "sed -i 's/^ char salt\\[10\\];$/ char salt[11];/' ./src/apg.c",
    # Debian 412618-preliminary.
    "sed -i -e 's/^typedef unsigned long UL ;/typedef u_int32_t UL ;/' " &
      "-e '/^#include <string.h>$/a #include <sys/types.h>' ./src/sha/sha.c",
    "sed -i 's/^typedef unsigned long   LONG ;$/typedef u_int32_t  LONG ;/' " &
      "./src/sha/sha.h",
    # Debian 759477-dictionary-parsing.
    "sed -i -e 's/^   if( tmp != NULL)$/   if( tmp == NULL)/' " &
      "-e '/^     string = tmp;$/,/^   else$/d' " &
      "-e 's/strlen(string) != strlen(pass)/strlen(tmp) != strlen(pass)/' " &
      "-e 's/strncmp(string, pass, strlen(pass))/strncmp(tmp, pass, strlen(pass))/' " &
      "./src/restrict.c",
    # Install the standalone tools under /usr without chown.
    "printf '\n.PHONY: repro_install\nrepro_install:\n" &
      "\tmkdir -p $(DESTDIR)/usr/bin $(DESTDIR)/usr/share/man/man1\n" &
      "\tcp apg apgbfm $(DESTDIR)/usr/bin/\n" &
      "\tcp doc/man/apg.1 doc/man/apgbfm.1 $(DESTDIR)/usr/share/man/man1/\n' " &
      ">> ./src/Makefile",
  ]
  ApgNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
  ]
  ApgBuildDeps* = [
    "libxcrypt",
  ]

package apgSource:
  versions:
    "2.2.3":
      sourceRevision = ApgVersion
      sourceUrl = ApgSourceUrl
      sourceRepository = ApgSourceRepository

  fetch:
    url: ApgSourceUrl
    sha256: ApgSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## Applies Debian's fixes to the extracted source.
    "sed"

  buildDeps:
    ## `crypt(3)` and <crypt.h> for `apg -y`.
    "libxcrypt"

  config:
    discard

  executable apg:
    discard

  executable apgbfm:
    discard

  build:
    setCurrentOwningPackageOverride("apgSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @ApgMakeVars,
        skipConfigure = true,
        installTarget = "repro_install",
        srcPatches = @ApgSourcePatches,
      )
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libxcrypt"
