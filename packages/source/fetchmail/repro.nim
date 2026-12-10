## `fetchmail` from source: retrieves mail from POP3 and IMAP servers and
## forwards it to local delivery, with TLS on OpenSSL.
##
## fetchmail 6.6.10 (2026-11-24), the newest stable release (the 7.0 line
## is still in alpha), from upstream's SourceForge download area. It is a
## `make dist` tarball: `configure`, the generated rcfile scanner and parser
## (`rcfile_l.c`, `rcfile_y.c`) and the message catalogs are included, so
## the build needs neither flex nor bison nor gettext's tools.
##
## Built in the cloud sandbox (V2): a path-mode `repro build` on Linux
## x86_64 on 2026-12-10. Path mode took OpenSSL from the build machine
## (3.6.1, found through pkg-config) instead of building the catalog's
## recipe. `fetchmail --version` reported `6.6.10+TLS+NLS`, and the
## executable links only libssl, libcrypto and libc.
##
## ## Source and sha256
##
## The sha256 equals the `SHA2-256` sum the maintainer published in the
## 6.6.10 release announcement on the fetchmail-announce list, and the
## sha256 SourceForge lists for the file; it was also recomputed from bytes
## downloaded for this recipe on 2026-12-10. The detached OpenPGP signature
## next to the tarball verifies with the maintainer's key.
##
## ## Configure options
##
## * `--with-ssl=openssl`: a module name instead of a directory, so
##   configure finds the sibling `packages/source/openssl` recipe through
##   pkg-config alone and does not probe `/usr/local/ssl`, `/usr` and the
##   other host directories it searches by default. fetchmail needs
##   OpenSSL 3.0.9 or newer, and refuses at run time a libssl older than
##   the headers it was built with.
## * `--disable-rpath`: configure would otherwise record the build
##   machine's OpenSSL library directory as a run path in the executable.
## * `--without-hesiod`: configure looks for Hesiod on the build machine
##   when not told; the catalog does not package it.
## * `--enable-nls`: messages in the user's language, through the C
##   library's gettext; on by default upstream and in nixpkgs.
## * `PYTHON=:`: configure enables the Tk configuration tool
##   `fetchmailconf` whenever it finds any Python 3. The catalog has no Tk,
##   so the recipe leaves the tool out, and removes the launcher script and
##   manual page `make install` still writes for it.
##
## POP3, IMAP, ETRN and ODMR are built, as upstream's defaults; POP2, RPA,
## NTLM, SDPS, OPIE, Kerberos, GSSAPI and SOCKS stay off, as upstream's
## defaults and nixpkgs leave them.
##
## ## Prior art
##
## nixpkgs `pkgs/by-name/fe/fetchmail/package.nix` (c96e97a94b23, at 6.6.7)
## builds the same kind of tarball with pkg-config, OpenSSL and Python 3,
## and passes only `--with-ssl=<openssl>`. It has no override arguments and
## no patches, so there is nothing to mirror. This recipe differs in
## `--with-ssl=openssl` (the module name rather than the store path, for
## the reason above), `--disable-rpath`, `--without-hesiod` and the
## missing `fetchmailconf`. Spack does not package fetchmail (spack-packages
## 6421b5b7866b).

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  FetchmailVersion* = "6.6.10"
  FetchmailSourceUrl* =
    "https://downloads.sourceforge.net/project/fetchmail/branch_6.6/" &
      "fetchmail-" & FetchmailVersion & ".tar.xz"
  FetchmailSourceHash* =
    "f32f1ecfdb99a243b6f7fef5d1b5f5aeac2bb0a45ce0162552d6063db3b48073"
  FetchmailSourceRepository* = "https://gitlab.com/fetchmail/fetchmail"
  FetchmailSourceRevision* = FetchmailVersion
    ## Upstream tags releases by bare version.
  FetchmailNativeBuildDeps* = [
    "awk",
    "make",
    "gcc >=11",
    "pkg-config",
  ]
  FetchmailBuildDeps* = [
    "openssl >=3.0.9",
  ]
  FetchmailRuntimeDeps* = [
    "openssl >=3.0.9",
  ]
  FetchmailConfigureOptions* = [
    "--with-ssl=openssl",
    "--disable-rpath",
    "--without-hesiod",
    "--enable-nls",
    "PYTHON=:",
  ]
  FetchmailPostInstallCommands* = [
    "rm -f \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin/fetchmailconf\" " &
      "\"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/share/man/man1/fetchmailconf.1\"",
  ]
    ## Removes what `make install` writes for the left-out `fetchmailconf`.

package fetchmailSource:
  versions:
    "6.6.10":
      sourceRevision = FetchmailSourceRevision
      sourceUrl = FetchmailSourceUrl
      sourceRepository = FetchmailSourceRepository

  fetch:
    url: FetchmailSourceUrl
    sha256: FetchmailSourceHash
    # The tarball wraps its tree in one `fetchmail-<version>` directory.
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "make"
    "gcc >=11"
    ## configure finds OpenSSL through pkg-config (`--with-ssl=openssl`).
    "pkg-config"

  buildDeps:
    "openssl >=3.0.9"

  config:
    discard

  executable fetchmail:
    discard

  build:
    setCurrentOwningPackageOverride("fetchmailSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @FetchmailConfigureOptions,
        postInstallCommands = @FetchmailPostInstallCommands)
      discard pkg.executable("fetchmail")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    ## libssl and libcrypto, no older than the headers of the build.
    "openssl >=3.0.9"
