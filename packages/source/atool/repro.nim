## atool, the archive front end, built from the upstream release source
## distribution.
##
## Release: atool 0.39.0 (2012-04-02), the latest release. Upstream's git
## repository on Savannah is empty, so there is nothing unreleased.
## Digest: upstream publishes no checksum, only a detached signature. The
## SHA-256 is of bytes downloaded for this recipe from `AtoolSourceUrl`;
## those bytes verify against `atool-0.39.0.tar.gz.sig` (key
## 4E6E 6521 EF30 0E30 457D 7AFB 8AAA C30E 7088 EFCB, the key Arch pins),
## and the digest equals the one in Debian's `atool_0.39.0-14.dsc`, Nixpkgs
## and Arch.
## Build: built in the cloud sandbox (V2) on 2026-12-10, with
## `repro build packages/source/atool --tool-provisioning=path` (reprobuild
## 0.2.38, perl 5.42.0). The installed script starts with
## `#!/usr/bin/env perl`, reports 0.39.0, and packs, lists and unpacks a
## `.tar.gz`.
##
## atool is one Perl script; nothing is compiled. `configure` only asks perl
## for its `#!` line, and `make` substitutes it and the configuration
## directory into the script. `make install` installs `atool` and links the
## front ends `aunpack`, `apack`, `als`, `acat`, `adiff` and `arepack` to it;
## the script picks its mode from the name it was run as. The archivers it
## drives (tar, gzip, unzip, ...) are optional and found on PATH at run time,
## so they are not dependencies of the package.
##
## Prior art: Nixpkgs `pkgs/by-name/at/atool/package.nix` (perl, and
## configure run by bash). Spack has no atool package. The recipe differs
## from Nixpkgs in three ways:
## - Instead of running configure with bash, it applies Gentoo's one-line
##   fix (bug 775158) for the only bashism, `${startperl:0:1}`, to the
##   shipped configure, so any POSIX sh runs it. Nothing regenerates
##   configure.
## - `--sysconfdir=/etc`, as Debian and Fedora pass, so atool reads the
##   `/etc/atool.conf` its manual documents.
## - After installation the script's `#!` line becomes `#!/usr/bin/env
##   perl`, as the catalog's autoconf recipe does for its Perl scripts, so
##   atool runs with the perl on PATH rather than the build machine's. This
##   drops upstream's `-w`, which only enables warnings.
## Nixpkgs exposes no option, so the recipe declares none. Its desktop entry
## for aunpack is not installed.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  AtoolVersion* = "0.39.0"
  AtoolSourceUrl* =
    "https://download.savannah.nongnu.org/releases/atool/atool-0.39.0.tar.gz"
  AtoolSourceSha256* =
    "aaf60095884abb872e25f8e919a8a63d0dabaeca46faeba87d12812d6efc703b"
  AtoolSourceRepository* = "https://savannah.nongnu.org/projects/atool"
  AtoolConfigureOptions* = ["--sysconfdir=/etc"]
  AtoolConfigureBashismFix* =
    "grep -q 'printf %.1s' src/configure || " &
    "sed -i 's/if test \"${startperl:0:1}\" = \"#\" ; then/" &
    "if test \"$(printf %.1s \"$startperl\")\" = \"#\" ; then/' " &
    "src/configure"
    ## Idempotent: a configure rerun over an already patched tree changes
    ## nothing.
  AtoolShebangRewrite* =
    "sed -i '1s|^.*$|#!/usr/bin/env perl|' " &
    "\"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin/atool\""
  AtoolCommands* = [
    "atool", "aunpack", "apack", "als", "acat", "adiff", "arepack",
  ]
  AtoolPerl* = "perl >=5.8.1"
    ## atool reads `${^UTF8LOCALE}`, which perl 5.8.1 introduced; it uses
    ## core modules only.

package atoolSource:
  versions:
    "0.39.0":
      sourceRevision = AtoolVersion
      sourceUrl = AtoolSourceUrl
      sourceRepository = AtoolSourceRepository

  fetch:
    url: AtoolSourceUrl
    sha256: AtoolSourceSha256
    extractStrip: 1

  nativeBuildDeps:
    # configure asks perl for its `#!` line and library directory.
    "perl"
    "make >=4"
    # Fetch and archive extraction commands.
    "sh"
    "rm"
    "mkdir"
    "curl"
    "mv"
    "sha256sum"
    "tar"
    "gzip"
    # configure, the script substitution and the `#!` rewrite.
    "sed"
    "grep"
    "awk"
    "touch"
    "chmod"
    # The front-end links `make install` creates, and artifact staging.
    "ln"
    "cp"

  config:
    discard

  executable atool:
    discard

  executable aunpack:
    discard

  executable apack:
    discard

  executable als:
    discard

  executable acat:
    discard

  executable adiff:
    discard

  executable arepack:
    discard

  build:
    setCurrentOwningPackageOverride("atoolSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @AtoolConfigureOptions,
        srcPatches = @[AtoolConfigureBashismFix],
        postInstallCommands = @[AtoolShebangRewrite])
      for command in AtoolCommands:
        discard pkg.executable(command)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "perl >=5.8.1"
