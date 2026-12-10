## GNU datamash from source: numeric, textual and statistical operations on
## the columns of text, for shell pipelines. It realizes the `datamash`
## package (`packages/interfaces/datamash`).
##
## ## Source and digest
##
## The 1.9 release tarball from ftp.gnu.org (2025-04-04), upstream's latest
## stable release. The SHA-256 below is the one upstream published in the
## release announcement ("GNU Datamash 1.9 released", info-gnu, 2025-04-04),
## and the bytes downloaded from ftp.gnu.org hash to it. The announcement
## names commit 39101c36 of the savannah repository as the `v1.9` tag.
##
## ## Build
##
## Plain autotools with no library dependencies, as Nixpkgs
## (`pkgs/by-name/da/datamash`) and Spack (`datamash`) build it: neither
## passes a configure option, and neither exposes a variant. The hash
## operations (md5, sha1, sha256, ...) use gnulib's built-in implementations;
## `--with-openssl` would link libcrypto instead, and no packager enables
## it. The release tarball's prebuilt man pages and info manual are
## installed as they are, so neither help2man nor makeinfo runs.
##
## Two options depart from Nixpkgs and Spack, which pass none:
##
## * `--disable-nls`, as the catalog's other GNU tools are built (gzip):
##   messages are not translated.
## * `--with-bash-completion-dir=/usr/share/bash-completion/completions`.
##   Upstream's default puts the completion under
##   `share/datamash/bash-completion.d/`, a directory neither bash-completion
##   nor `repro home apply` searches, so the completion never loads; the
##   option installs it as `share/bash-completion/completions/datamash`, the
##   layout both read. Upstream's `global` setting asks pkg-config where
##   bash-completion keeps its completions, normally this same directory;
##   naming it keeps pkg-config out of the build.
##
## The build installs two commands, `datamash` and `decorate` (sorting
## helper for keys like IP addresses and roman numerals).
##
## Built in the cloud sandbox (V2), 2026-12-10: `repro build
## --tool-provisioning=path` with the engine of reprobuild 053c9e1 and gcc
## 15.2 installs `datamash`, `decorate`, their man pages and
## `share/bash-completion/completions/datamash`; `datamash --version`
## answers 1.9, and `datamash mean 2` over a four-row column prints 3.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DatamashVersion* = "1.9"
  DatamashSourceUrl* =
    "https://ftp.gnu.org/gnu/datamash/datamash-" & DatamashVersion & ".tar.gz"
  DatamashSourceSha256* =
    "f382ebda03650dd679161f758f9c0a6cc9293213438d4a77a8eda325aacb87d2"
  DatamashSourceRepository* = "https://git.savannah.gnu.org/git/datamash.git"
  DatamashConfigureOptions* = [
    "--disable-dependency-tracking",
    "--disable-nls",
    "--with-bash-completion-dir=/usr/share/bash-completion/completions",
  ]
  DatamashNativeBuildDeps* = [
    "gcc >=11",
    "make >=4",
    "sh",
    "rm",
    "mkdir",
    "curl",
    "mv",
    "sha256sum",
    "tar",
    "gzip",
    "find",
    "sed",
    "grep",
    "cmp",
    "diff",
    "awk",
    "cp",
    "chmod",
    "patchelf",
  ]

package datamashSource:
  versions:
    "1.9":
      sourceRevision = "v" & DatamashVersion
      sourceUrl = DatamashSourceUrl
      sourceRepository = DatamashSourceRepository

  fetch:
    url: DatamashSourceUrl
    sha256: DatamashSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # Compiler and release-tarball build driver.
    "gcc >=11"
    "make >=4"
    # Fetch and archive extraction commands (a gzip-compressed tarball).
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "gzip"
    # Configure probes and generated-file transforms.
    "find"
    "sed"
    "grep"
    "cmp"
    "diff"
    "awk"
    # Artifact staging and runtime-path normalization.
    "cp"
    "chmod"
    "patchelf"

  config:
    discard

  executable datamash:
    discard

  executable decorate:
    discard

  build:
    setCurrentOwningPackageOverride("datamashSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @DatamashConfigureOptions)
      discard pkg.executable("datamash")
      discard pkg.executable("decorate")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
