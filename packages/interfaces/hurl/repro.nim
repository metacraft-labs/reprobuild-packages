## hurl — run HTTP requests written in plain-text `.hurl` files and check
## their responses (Orange-OpenSource/hurl).
##
## `packages/source/hurl` builds the same release from source, linking the
## catalog's libcurl and libxml2.
##
## Version 8.0.1, the version the source recipe builds: 8.1.0 needs a newer
## Rust than the catalog realizes, and the two realizations of one package
## pin one version.
##
## * Nix: nixpkgs's `hurl` attribute, which the catalog's pinned revision
##   carries at 7.1.0.
## * Linux x86_64: `hurl-8.0.1-x86_64-unknown-linux-gnu.tar.gz`, which holds
##   `bin/hurl` (and `bin/hurlfmt`, man pages and completions) under a
##   `hurl-8.0.1-x86_64-unknown-linux-gnu/` directory that `stripComponents`
##   removes. Unlike the source build's dependencies, this executable's are
##   the HOST's: it is dynamically linked and loads `libcurl.so.4` and
##   `libxml2.so.2` from the system, with glibc 2.34 or newer. The libcurl
##   must be an OpenSSL build (the executable asks for its symbols at
##   version `CURL_OPENSSL_4`), and the libxml2 older than 2.14, which
##   renamed the library `libxml2.so.16`.
##
## The SHA-256 below is the one upstream publishes beside the archive
## (`.sha256`), and the archive downloaded on 2026-12-10 hashes to it. Only
## the Linux x86_64 archive is pinned here.

import repro_project_dsl
import repro_dsl_stdlib/nixpkgs_pin

const
  HurlVersion = "8.0.1"
  HurlBase = "https://github.com/Orange-OpenSource/hurl/releases/download/" &
    HurlVersion & "/hurl-" & HurlVersion & "-"

package hurl:
  provisioning:
    nixPackage "nixpkgs#hurl", executablePath = "bin/hurl",
      nixpkgsRev = CanonicalNixpkgsRev,
      nixpkgsNarHash = CanonicalNixpkgsNarHash

    tarball url = HurlBase & "x86_64-unknown-linux-gnu.tar.gz",
      sha256 = "cac7c4670d69444db120edb21fe06c97ba8c80dcc52279957c8dd18f05fb0c06",
      archiveType = "tar.gz",
      stripComponents = 1,
      executablePath = "bin/hurl",
      packageId = "hurl@" & HurlVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:hurl@" & HurlVersion &
        ":linux-x86_64:sha256:cac7c4670d69444db120edb21fe06c97ba8c80dcc52279957c8dd18f05fb0c06",
      version = HurlVersion
