## tcsh from source: the C shell with file-name completion and command-line
## editing, the csh-family login shell of the BSDs.
##
## Realizes the `tcsh` interface (`packages/interfaces/tcsh`).
##
## ## Source and digest
##
## 6.24.16, the latest release on astron.com, tcsh's primary distribution
## site. Upstream publishes a detached signature (`.asc`), not a checksum
## file, so the SHA-256 below was computed over the release tarball
## downloaded from the URL in `fetch:` on 2026-12-10. Nixpkgs pins the same
## digest for 6.24.16.
##
## ## Prior art
##
## Nixpkgs (`pkgs/by-name/tc/tcsh/package.nix`) runs a plain configure with
## no flags and no patches against ncurses and libxcrypt. Spack
## (`packages/tcsh/package.py`) has no variants, the same two libraries,
## Fedora's man-page patch, and a `csh` symlink to `tcsh` after install.
## This recipe follows Nixpkgs, and offers Spack's symlink as an option:
##
## * `cshLink` (default off, as in Nixpkgs): also install `bin/csh` as a
##   symlink to `tcsh`, for scripts that start with `#!/bin/csh`.
##
## One deliberate difference: `--disable-nls-catalogs`. Upstream builds the
## message catalogs only when `gencat` (a glibc tool) happens to be on
## `PATH` at configure time; a build action's `PATH` holds only declared
## tools, so the flag makes the absence explicit instead of depending on
## what the host offers. The shell's messages stay in English.
##
## Not built; checked by its contract test only.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  TcshVersion* = "6.24.16"
  TcshSourceUrl* = "https://astron.com/pub/tcsh/tcsh-" & TcshVersion & ".tar.gz"
  TcshSourceSha256* =
    "4208cf4630fb64d91d81987f854f9570a5a0e8a001a92827def37d0ed8f37364"
  TcshConfigureOptions* = @["--disable-nls-catalogs"]
  TcshCshLinkConfigKey* = "package.tcshSource.cshLink"
    ## The key of the `cshLink` configurable the `config:` block declares.

func tcshPostInstallCommands*(cshLink = false): seq[string] =
  ## The commands run after `make install`. Rendered by a function so the
  ## build and the contract test cannot disagree.
  if cshLink:
    result.add("ln -sfn tcsh \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin/csh\"")

proc tcshCshLinkRequested*(): bool =
  ## The `cshLink` configurable, `false` unless overridden. Read through
  ## the key-only reader, so a misspelt key fails instead of quietly
  ## answering with a default.
  readConfigurable[bool](TcshCshLinkConfigKey)

package tcshSource:
  versions:
    "6.24.16":
      sourceRevision = "TCSH6_24_16"
      sourceUrl = TcshSourceUrl
      sourceRepository = "https://github.com/tcsh-org/tcsh.git"

  fetch:
    url: "https://astron.com/pub/tcsh/tcsh-6.24.16.tar.gz"
    sha256: "4208cf4630fb64d91d81987f854f9570a5a0e8a001a92827def37d0ed8f37364"
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "make"
    # Also the build-machine compiler: the build runs a helper (`gethost`)
    # compiled through CC_FOR_BUILD to generate `host.defs`.
    "gcc >=11"

  buildDeps:
    # Terminal capabilities for the line editor.
    "ncurses >=6.0"
    # crypt() for the `-l` login path's password check.
    "libxcrypt"

  config:
    ## Also install `csh` as a symlink to `tcsh`, as Spack does.
    cshLink: bool = false

  executable tcsh:
    discard

  build:
    setCurrentOwningPackageOverride("tcshSource")
    try:
      let pkg = autotools_package(srcDir = "./src",
        configureOptions = TcshConfigureOptions,
        postInstallCommands = tcshPostInstallCommands(tcshCshLinkRequested()))
      discard pkg.executable("tcsh")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "ncurses >=6.0"
    "libxcrypt"
