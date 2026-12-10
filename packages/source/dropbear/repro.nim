## Dropbear 2026.95, the small SSH server and client, built from upstream's
## release tarball. Not built.
##
## Source: https://matt.ucc.asn.au/dropbear/releases/dropbear-2026.95.tar.bz2,
## the latest release (2026-12-09). The SHA-256 below is the one upstream
## publishes for it in the signed `SHA256SUM.asc` beside the releases; the
## bytes downloaded on 2026-12-10 match it.
##
## The build follows nixpkgs (`pkgs/by-name/dr/dropbear/package.nix`):
## upstream's configure and make against zlib (transport compression) and
## libxcrypt (`crypt()`, for password logins), with upstream's program set:
## `dropbear`, `dbclient`, `dropbearkey` and `dropbearconvert`. Spack has no
## dropbear package. Where this recipe differs from nixpkgs:
##
## * Options go in `localoptions.h` in the build directory, the file
##   upstream's `default_options.h` names for local customisation. nixpkgs
##   passes the same macros through `CFLAGS`, which also replaces upstream's
##   default `-Os -W -Wall`.
## * `sftpServerPath` is nixpkgs' `sftpPath` argument. It keeps upstream's
##   default, `/usr/libexec/sftp-server`, which is where the catalog's openssh
##   recipe installs `sftp-server`; nixpkgs defaults to a NixOS profile path.
## * `scp` is nixpkgs' `enableSCP`, off by default as there: it adds
##   upstream's `scp` to the programs and, as nixpkgs does, a `dbscp` link to
##   it, since `scp` is also OpenSSH's name.
## * `sessionPath` and `rootSessionPath` set the PATH a session starts with
##   (upstream's `DEFAULT_PATH` and `DEFAULT_ROOT_PATH`, whose defaults they
##   keep). nixpkgs patches the server to hand its own PATH to sessions
##   instead, because NixOS has no `/usr/bin`; the catalog installs under
##   `/usr`, so the upstream behaviour stays and becomes configurable.
## * `--enable-bundled-libtom`: Dropbear uses its bundled libtomcrypt and
##   libtommath, as it does in nixpkgs, whose inputs carry no system copy.
##   The flag states that choice instead of leaving it to whatever the build
##   host has installed.
## * nixpkgs' `DROPBEAR_PATH_SSH_PROGRAM` (its store path of `dbclient`, which
##   `scp` runs) and its make `VPATH` (to find its libc) are Nix store
##   details. Upstream's `/usr/bin/dbclient` is right for the catalog's prefix.

import std/strutils

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  DropbearVersion* = "2026.95"
  DropbearSourceUrl* =
    "https://matt.ucc.asn.au/dropbear/releases/dropbear-2026.95.tar.bz2"
  DropbearSourceHash* =
    "931b8ed5e8f5493951af656bf0e52164e7cc49a073f8942fabb580472680ad36"
  DropbearSourceRepository* = "https://github.com/mkj/dropbear"
  DropbearSourceRevision* = "DROPBEAR_2026.95"
  DropbearNativeBuildDeps* = ["awk", "diff", "make", "gcc >=11"]
  DropbearLinkDeps* = ["zlib", "libxcrypt"]
  DropbearPrograms* = ["dropbear", "dbclient", "dropbearkey", "dropbearconvert"]
  DropbearConfigureOptions* = ["--enable-bundled-libtom"]
  DropbearDefaultSftpServerPath* = "/usr/libexec/sftp-server"
  DropbearDefaultSessionPath* = "/usr/bin:/bin"
  DropbearDefaultRootSessionPath* = "/usr/sbin:/usr/bin:/sbin:/bin"
  DropbearScpConfigKey* = "package.dropbearSource.scp"
  DropbearSftpServerPathConfigKey* = "package.dropbearSource.sftpServerPath"
  DropbearSessionPathConfigKey* = "package.dropbearSource.sessionPath"
  DropbearRootSessionPathConfigKey* =
    "package.dropbearSource.rootSessionPath"

func dropbearPrograms*(scp = false): seq[string] =
  ## The programs make builds and installs: upstream's default set, plus
  ## `scp` when the `scp` configurable asks for it.
  result = @DropbearPrograms
  if scp:
    result.add("scp")

func dropbearMakeVars*(scp = false): seq[string] =
  ## Shared by the compile and the install invocation, so both agree on the
  ## program set.
  @["PROGRAMS=" & dropbearPrograms(scp).join(" ")]

func dropbearLocalOptions*(sftpServerPath = DropbearDefaultSftpServerPath;
                           sessionPath = DropbearDefaultSessionPath;
                           rootSessionPath = DropbearDefaultRootSessionPath):
                           seq[string] =
  ## The lines of `localoptions.h`. Each value becomes a C string literal and
  ## a single-quoted shell word, so the characters that would end either
  ## are refused instead of producing a different program.
  for (name, value) in [("sftpServerPath", sftpServerPath),
                        ("sessionPath", sessionPath),
                        ("rootSessionPath", rootSessionPath)]:
    if value.len == 0 or not value.startsWith("/"):
      raise newException(ValueError,
        "dropbear: " & name & " must be an absolute path, got '" & value & "'")
    for c in value:
      if c in {'"', '\'', '\\', '\n', '\r', '\0'}:
        raise newException(ValueError,
          "dropbear: " & name & " must not contain quotes, backslashes " &
          "or line breaks")
  @[
    "#define SFTPSERVER_PATH \"" & sftpServerPath & "\"",
    "#define DEFAULT_PATH \"" & sessionPath & "\"",
    "#define DEFAULT_ROOT_PATH \"" & rootSessionPath & "\"",
  ]

func dropbearLocalOptionsCommand*(lines: openArray[string]): string =
  ## Writes `localoptions.h` into the configured build directory, where
  ## upstream's Makefile looks for it (`./localoptions.h`, on `-I.`).
  result = "printf '%s\\n'"
  for line in lines:
    result.add(" '" & line & "'")
  result.add(" > localoptions.h")

const DropbearScpLinkCommand* =
  "ln -s scp \"$REPRO_AUTOTOOLS_INSTALL_ROOT/usr/bin/dbscp\""
  ## `scp` only: the `dbscp` name nixpkgs also gives Dropbear's scp.

proc dropbearScpRequested*(): bool =
  readConfigurable[bool](DropbearScpConfigKey)

proc dropbearConfiguredLocalOptions*(): seq[string] =
  ## `localoptions.h` from the resolved configurables, read through the
  ## key-only reader so a misspelt key fails instead of answering with a
  ## default.
  dropbearLocalOptions(
    readConfigurable[string](DropbearSftpServerPathConfigKey),
    readConfigurable[string](DropbearSessionPathConfigKey),
    readConfigurable[string](DropbearRootSessionPathConfigKey))

package dropbearSource:
  versions:
    "2026.95":
      sourceRevision = DropbearSourceRevision
      sourceUrl = DropbearSourceUrl
      sourceRepository = DropbearSourceRepository

  fetch:
    url: DropbearSourceUrl
    sha256: DropbearSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "diff"
    "make"
    "gcc >=11"

  buildDeps:
    "zlib"
    "libxcrypt"

  config:
    ## Also build upstream's `scp` (and link it as `dbscp`). Off by default,
    ## as nixpkgs' `enableSCP`: OpenSSH's scp is the usual one.
    scp: bool = false
    ## The SFTP server the SSH server starts for the `sftp` subsystem.
    sftpServerPath: string = "/usr/libexec/sftp-server"
    ## The PATH a user's session starts with.
    sessionPath: string = "/usr/bin:/bin"
    ## The PATH a root session starts with.
    rootSessionPath: string = "/usr/sbin:/usr/bin:/sbin:/bin"

  executable dropbear:
    discard

  executable dbclient:
    discard

  executable dropbearkey:
    discard

  executable dropbearconvert:
    discard

  build:
    setCurrentOwningPackageOverride("dropbearSource")
    try:
      let scp = dropbearScpRequested()
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @DropbearConfigureOptions,
        makeVars = dropbearMakeVars(scp),
        postConfigureCommands = @[
          dropbearLocalOptionsCommand(dropbearConfiguredLocalOptions())],
        postInstallCommands =
          (if scp: @[DropbearScpLinkCommand] else: @[]),
        configureOutputFiles = @["Makefile", "localoptions.h"])
      discard pkg.executable("dropbear")
      discard pkg.executable("dbclient")
      discard pkg.executable("dropbearkey")
      discard pkg.executable("dropbearconvert")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "zlib"
    "libxcrypt"
