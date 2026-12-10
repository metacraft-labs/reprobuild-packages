## autossh 1.4g, built from upstream's release tarball. Not built.
##
## autossh starts a copy of ssh, watches it, and restarts it when it dies or
## stops passing traffic, which keeps port forwardings and tunnels up.
##
## Source: https://www.harding.motd.ca/autossh/autossh-1.4g.tgz, the latest
## release. The SHA-256 below is the one upstream publishes for it in
## `autossh-1.4g.cksums` beside the tarball; the bytes downloaded on
## 2026-12-10 match it.
##
## The build follows nixpkgs (`pkgs/by-name/au/autossh/package.nix`) and
## Spack (`autossh`): upstream's configure and make, one C program, no
## libraries.
##
## * `ac_cv_func_malloc_0_nonnull=yes` and `ac_cv_func_realloc_0_nonnull=yes`
##   are the answers nixpkgs presets too. glibc's `malloc(0)` and
##   `realloc(NULL, 0)` return usable pointers; when configure cannot run its
##   probe (a cross build) it would otherwise substitute `rpl_malloc`, which
##   autossh does not provide.
## * The ssh program autossh starts is fixed at configure time
##   (`--with-ssh`; `AUTOSSH_PATH` still overrides it at run time). nixpkgs
##   puts openssh in the build inputs so that configure finds and bakes in
##   its store path. Here the `sshPath` configurable names it and defaults to
##   `/usr/bin/ssh`, where the catalog's openssh recipe installs `ssh`, so
##   openssh is a runtime dependency only.
## * Spack also depends on libnsl. configure only probes it
##   (`AC_CHECK_LIB(nsl, gethostbyname)`) and glibc provides `gethostbyname`
##   itself, so it is not declared.
## * The build runs in the source tree, as in nixpkgs: upstream's
##   hand-written Makefile includes `config.h` and installs `CHANGES`,
##   `README`, `autossh.host`, `rscreen` and `autossh.1` from the working
##   directory, so it does not build out of tree.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  AutosshVersion* = "1.4g"
  AutosshSourceUrl* = "https://www.harding.motd.ca/autossh/autossh-1.4g.tgz"
  AutosshSourceHash* =
    "5fc3cee3361ca1615af862364c480593171d0c54ec156de79fc421e31ae21277"
  AutosshHomepage* = "https://www.harding.motd.ca/autossh/"
  AutosshNativeBuildDeps* = ["awk", "diff", "make", "gcc >=11"]
  AutosshRuntimeDeps* = ["openssh"]
  AutosshDefaultSshPath* = "/usr/bin/ssh"
  AutosshSshPathConfigKey* = "package.autosshSource.sshPath"

func autosshConfigureOptions*(sshPath = AutosshDefaultSshPath): seq[string] =
  ## configure's arguments. The ssh path is passed as one word, so it must
  ## be an absolute path without whitespace or quotes.
  if sshPath.len == 0 or sshPath[0] != '/':
    raise newException(ValueError,
      "autossh: sshPath must be an absolute path, got '" & sshPath & "'")
  for c in sshPath:
    if c in {' ', '\t', '\n', '\r', '"', '\'', '\\', '\0'}:
      raise newException(ValueError,
        "autossh: sshPath must not contain whitespace, quotes or backslashes")
  @[
    "--with-ssh=" & sshPath,
    "ac_cv_func_malloc_0_nonnull=yes",
    "ac_cv_func_realloc_0_nonnull=yes",
  ]

proc autosshSshPath*(): string =
  ## The resolved `sshPath` configurable, read through the key-only reader
  ## so a misspelt key fails instead of answering with a default.
  readConfigurable[string](AutosshSshPathConfigKey)

package autosshSource:
  versions:
    "1.4g":
      sourceRevision = AutosshVersion
      sourceUrl = AutosshSourceUrl
      sourceRepository = AutosshHomepage

  fetch:
    url: AutosshSourceUrl
    sha256: AutosshSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "awk"
    "diff"
    "make"
    "gcc >=11"

  config:
    ## The ssh program autossh starts unless `AUTOSSH_PATH` names another.
    sshPath: string = "/usr/bin/ssh"

  executable autossh:
    discard

  build:
    setCurrentOwningPackageOverride("autosshSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        buildDir = "src",
        configureOptions = autosshConfigureOptions(autosshSshPath()))
      discard pkg.executable("autossh")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "openssh"
