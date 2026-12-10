## cronie built from its upstream release tarball.
##
## cronie is the cron daemon `crond`, with `crontab` to edit user tables,
## `cronnext` to print a job's next run, and the integrated `anacron` for
## jobs on machines that are not always on.
##
## Digest: computed from the downloaded bytes. Upstream publishes no
## checksum and no signature. Debian's `cronie_1.7.2-6.dsc` pins the same
## SHA-256; Fedora, Alpine and Gentoo pin the same bytes by SHA-512.
##
## Build status: built in the cloud sandbox (V2): a path-mode `repro build`
## with pam from its source recipe, then `crond -V`, and `crontab -l -u
## root` against an empty and a populated spool.
##
## Prior art. nixpkgs (`pkgs/by-name/cr/cronie/package.nix`) builds the git
## tag with autoreconf, applies upstream commit 09c630c6 for C23 compilers,
## and passes `--localstatedir=/var --sysconfdir=/etc`. It builds without
## PAM and has no options. Spack's cronie (up to 1.7.1) passes no flags and
## has no variants. The release tarball carries a generated `configure`, so
## this recipe needs no autoreconf. It differs from nixpkgs in these ways:
##
##   * `--with-pam` builds against the catalog's `pam`: crond opens a PAM
##     session for each job, and `make install` adds `/etc/pam.d/crond`.
##     This is upstream's file, which includes `system-auth`.
##     `--without-selinux --without-audit` keep SELinux and audit off.
##     Fedora enables all three.
##   * `--with-inotify` lets crond notice changed crontabs at once, as
##     Fedora, Arch and Gentoo build it. Upstream leaves it off.
##   * `--with-editor=/usr/bin/vi` pins `crontab -e`'s fallback editor.
##     Otherwise configure looks for `vi` on the build machine and compiles
##     in the path it finds.
##   * `--runstatedir=/run` puts `crond.pid` in `/run`.
##   * Commit 09c630c6 is applied as the two `sed` edits it makes to
##     `src/entry.c` and `src/funcs.h`, which give `load_entry`'s error
##     callback a prototype. GCC 15 defaults to C23 and rejects the old
##     declaration.
##   * Upstream's `contrib/cronie.systemd` is installed as
##     `/usr/lib/systemd/system/cronie.service`, the name Arch and Debian
##     use. Fedora calls it `crond.service`. `make install` does not install
##     it.
##
## anacron is built, as upstream, nixpkgs and the distributions build it.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  CronieVersion* = "1.7.2"
  CronieSourceRevision* = "cronie-" & CronieVersion
  CronieSourceUrl* =
    "https://github.com/cronie-crond/cronie/releases/download/" &
      CronieSourceRevision & "/cronie-" & CronieVersion & ".tar.gz"
  CronieSourceHash* =
    "f1da374a15ba7605cf378347f96bc8b678d3d7c0765269c8242cfe5b0789c571"
  CronieSourceRepository* = "https://github.com/cronie-crond/cronie"
  CronieConfigureOptions* = [
    "--sysconfdir=/etc",
    "--localstatedir=/var",
    "--runstatedir=/run",
    "--with-pam",
    "--without-selinux",
    "--without-audit",
    "--with-inotify",
    "--with-editor=/usr/bin/vi",
  ]
  CronieSourcePatches* = [
    ## Upstream commit 09c630c6: a prototype for `load_entry`'s callback.
    "sed -i 's/void (\\*error_func) ()/void (*error_func) (const char *)/' " &
      "./src/src/entry.c",
    "sed -i 's/void (\\*)(), struct passwd/" &
      "void (*)(const char *), struct passwd/' ./src/src/funcs.h",
  ]
  CronieSystemdUnitDir* = "/usr/lib/systemd/system"
  CroniePostInstallCommands* = [
    "install -D -m 0644 ./src/contrib/cronie.systemd " &
      "\"$REPRO_AUTOTOOLS_INSTALL_ROOT" & CronieSystemdUnitDir &
      "/cronie.service\"",
  ]
  CronieCommands* = [
    "crond",
    "crontab",
    "cronnext",
    "anacron",
  ]
  CronieNativeBuildDeps* = [
    "awk",
    "cmp",
    "diff",
    "make",
    "gcc >=11",
  ]
  CronieBuildDeps* = [
    "pam",
  ]

package cronieSource:
  versions:
    "1.7.2":
      sourceRevision = CronieSourceRevision
      sourceUrl = CronieSourceUrl
      sourceRepository = CronieSourceRepository

  fetch:
    url: CronieSourceUrl
    sha256: CronieSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The generated `configure` uses awk, cmp and diff.
    "awk"
    "cmp"
    "diff"
    "make"
    "gcc >=11"

  buildDeps:
    ## `libpam`: crond opens a PAM session for each job it runs.
    "pam"

  config:
    discard

  executable crond:
    ## `/usr/sbin/crond`. `crond -V` prints the version.
    discard

  executable crontab:
    ## `/usr/bin/crontab`. Not installed setuid; the image decides that.
    discard

  executable cronnext:
    discard

  executable anacron:
    ## `/usr/sbin/anacron`.
    discard

  build:
    setCurrentOwningPackageOverride("cronieSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src",
        configureOptions = @CronieConfigureOptions,
        srcPatches = @CronieSourcePatches,
        postInstallCommands = @CroniePostInstallCommands)
      for command in CronieCommands:
        discard pkg.executable(command)
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "pam"
