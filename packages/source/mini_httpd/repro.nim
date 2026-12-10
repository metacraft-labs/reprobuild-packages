## mini_httpd built from ACME Labs' release tarball.
##
## mini_httpd is a small HTTP server: static files, CGI, basic
## authentication, virtual hosts and, built against OpenSSL, HTTPS. It
## ships `htpasswd` for its password files. The recipe realizes the
## `mini_httpd` interface.
##
## ## Source and digest
##
## 1.30, the release the project page links (acme.com/software/mini_httpd).
## Its changelog already lists a 1.31, but inside an HTML comment, and no
## 1.31 tarball is published. Upstream publishes no checksum, so the
## SHA-256 is computed over the tarball downloaded for this recipe; the
## copies served by acme.com and www.acme.com were byte-identical.
##
## 1.30 is affected by CVE-2019-13596 (unbounded memory allocation while
## reading a request, a denial of service). The unpublished 1.31 entry
## describes the fix; this recipe carries no patch for it.
##
## Build status: not built.
##
## ## Build
##
## Upstream's Makefile, driven without a configure step:
##
## * `CC=gcc`: the Makefile hard-codes `cc`; the recipe names the compiler
##   it declares.
## * TLS (`tls`, on): `SSL_DEFS=-DUSE_SSL` and `SSL_LIBS=-lssl -lcrypto`,
##   the definitions the Makefile ships commented out, against the catalog's
##   OpenSSL. `SSL_INC` stays empty: the OpenSSL headers and libraries come
##   through the build dependencies' search paths. Upstream's default is
##   off; the recipe turns it on because HTTPS is why one picks mini_httpd.
## * `-lcrypt` for the `crypt(3)` behind basic authentication, from the
##   catalog's libxcrypt.
## * The `install` target ignores `DESTDIR`, so `BINDIR` and `MANDIR` are
##   given to the install invocation with `$(DESTDIR)` in front, which make
##   expands: `usr/sbin/{mini_httpd,htpasswd}` and the two manual pages.
##
## Upstream's `CFLAGS` (`-O -ansi -pedantic` and warnings) and `LDFLAGS`
## (`-s`) stay as shipped. Neither nixpkgs nor Spack packages this program:
## nixpkgs's `mini-httpd` is the unrelated GNU Savannah server.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  MiniHttpdVersion* = "1.30"
  MiniHttpdSourceUrl* =
    "https://acme.com/software/mini_httpd/mini_httpd-" & MiniHttpdVersion &
    ".tar.gz"
  MiniHttpdSourceSha256* =
    "9c4481802af8dde2e164062185c279e9274525c3af93d014fdc0b80cf30bca6e"
  MiniHttpdHomepage* = "https://acme.com/software/mini_httpd/"

  MiniHttpdTlsKey* = "package.miniHttpdSource.tls"

  MiniHttpdInstallMakeVars* = [
    "BINDIR=$(DESTDIR)/usr/sbin",
    "MANDIR=$(DESTDIR)/usr/share/man",
  ]

  MiniHttpdNativeBuildDeps* = [
    "make",
    "gcc >=11",
    "sed",
  ]
  MiniHttpdBuildDeps* = [
    "openssl >=3.0",
    "libxcrypt",
  ]

func miniHttpdMakeVars*(tls: bool = true): seq[string] =
  ## The make variables of the build and install invocations for one choice
  ## of the `tls` configurable. Rendered by a function so the build and the
  ## tests cannot disagree.
  result = @["CC=gcc"]
  if tls:
    result.add("SSL_DEFS=-DUSE_SSL")
    result.add("SSL_LIBS=-lssl -lcrypto")

package miniHttpdSource:
  versions:
    "1.30":
      sourceRevision = MiniHttpdVersion
      sourceUrl = MiniHttpdSourceUrl
      sourceRepository = MiniHttpdHomepage

  fetch:
    url: MiniHttpdSourceUrl
    sha256: MiniHttpdSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    ## The Makefile generates `mime_types.h` and `mime_encodings.h` with sed.
    "sed"

  buildDeps:
    ## libssl and libcrypto for HTTPS.
    "openssl >=3.0"
    ## libcrypt for `crypt(3)`.
    "libxcrypt"

  config:
    ## Build HTTPS support against the catalog's OpenSSL. On here; the
    ## Makefile ships it commented out.
    tls: bool = true

  executable mini_httpd:
    ## `usr/sbin/mini_httpd`, the server.
    discard

  executable htpasswd:
    ## `usr/sbin/htpasswd`, which writes mini_httpd's `.htpasswd` files.
    discard

  build:
    setCurrentOwningPackageOverride("miniHttpdSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions =
          miniHttpdMakeVars(tls = readConfigurable[bool](MiniHttpdTlsKey)),
        skipConfigure = true,
        installMakeVars = @MiniHttpdInstallMakeVars)
      discard pkg.executable("mini_httpd")
      discard pkg.executable("htpasswd")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "openssl >=3.0"
    "libxcrypt"
