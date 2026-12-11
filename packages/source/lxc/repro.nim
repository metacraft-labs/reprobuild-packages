## LXC, from the 6.0 long-term-support series, built from its release tarball.
##
## LXC is the userspace interface to the kernel's containment features:
## namespaces, cgroups, seccomp, capabilities and AppArmor/SELinux
## profiles. It installs `liblxc`, the `lxc-*` commands that drive it
## (`lxc-start`, `lxc-attach`, `lxc-info`, ...), the helpers
## `lxc-user-nic`, `lxc-usernsexec` and `lxc-monitord`, and the `lxc-net`
## service that gives containers a NAT bridge. Android container runtimes on
## Linux start and attach to their container through these commands.
##
## ## Privileges
##
## Nothing this recipe installs is setuid or setgid. Upstream's Meson file
## installs `lxc-user-nic` setuid root (mode 4755), so that unprivileged
## users can attach a container's veth pair to a bridge. As the catalog's
## other recipes drop their setuid bits at build time (util-linux's
## `--disable-makeinstall-setuid`, iputils' `NO_SETCAP_OR_SUID`, libcap's
## `RAISE_SETFCAP=no`), a source patch removes that `install_mode`, and the
## patch step fails if any `meson.build` still asks for a setuid or setgid
## mode, so a version bump that moves the line cannot slip it back in. After
## `meson install`, a check fails the build if any file in the install tree
## (other than a directory) is setuid or setgid; the staged artifacts and
## the install mirror wait for it.
##
## Unprivileged containers therefore need privileges this package does not
## grant: `lxc-user-nic` setuid root (for veth networking), and
## `newuidmap`/`newgidmap` from shadow-utils, setuid or with file
## capabilities (for the id maps `lxc-usernsexec` and `lxc-start` write).
## The system configuration that enables unprivileged containers must grant
## them explicitly. Privileged containers, started by root, need neither.
##
## The fetch pins the release tarball from linuxcontainers.org by its
## SHA-256; its detached signature verifies against Stéphane Graber's release
## key. 6.0.6 is the newest 6.0 LTS release; Nixpkgs' last 6.0 recipe (on
## its 25.11 branch) is the same version, built from the GitHub tag.
##
## ## Configuration
##
## Meson options follow Nixpkgs' `lxc`: init files installed, state
## directories left to the system (`install-state-dirs=false`), no RPM spec
## file, and the commands as one multi-call `lxc` binary with `lxc-*`
## symlinks (`tools-multicall=true`, `tools=false`). Paths that Nixpkgs
## points into its store are pinned here to the FHS locations instead:
## `distrosysconfdir=default` (upstream otherwise picks `sysconfig` or
## `default` by probing the BUILD host's `/etc`), and `systemd-unitdir`
## (otherwise asked of a systemd pkg-config file this recipe does not
## depend on). Deviations, each because the catalog lacks the dependency:
##
##   * `man=false`: the manual pages need docbook2x.
##   * `apparmor=false`, `selinux=false`: libapparmor and libselinux. Both
##     are optional in upstream's `meson.build`, so leaving them on would
##     let the result depend on what the build host has.
##
## Spack's `lxc` stops at 4.0 and has no variants. Upstream's own meson
## options for the features the catalog can supply are mirrored as
## configurables, with upstream's (and Nixpkgs') defaults:
##
##   * `seccomp` (on): seccomp policies, via libseccomp.
##   * `capabilities` (on): capability dropping, via libcap.
##   * `openssl` (on): openssl-backed checksums of downloaded images.
##   * `dbus` (on): placing containers in systemd-managed cgroups over
##     D-Bus.
##
## `SOURCE_DATE_EPOCH` is set because `meson.build` otherwise stamps the
## configure step with the current time. It is the value the catalog's
## Python recipes use. `meson.build` runs `sh` and requires `date`
## (coreutils) to read it.
##
## Two outcomes are still decided by what the build environment provides,
## not by an option:
##
##   * PAM: `meson.build` looks for libpam even with `pam-cgroup=false`
##     (the lookup is only optional then), and when it finds one it adds
##     `-lpam` to `lxc.pc`'s private libraries. This recipe does not
##     declare pam, so that depends on whether the build environment has it.
##   * `init.lxc.static`: the statically linked init is built only when a
##     static libcap and a static libc link; otherwise only the dynamic
##     `init.lxc` is installed.
##
## Some installed hooks and templates (`hooks/dhclient`, `templates/lxc-oci`,
## ...) are bash scripts (`#!/bin/bash`); `bash` is not declared at run
## time, so a system that uses them provides it.
##
## ## Not included
##
## LXC's `main` branch has two fixes to `lxc-copy`'s rewrite of a cloned
## container's `/etc/hostname` (commits 6424a91a and fa12709a, July 2026:
## open it with `openat2(RESOLVE_IN_ROOT)` so a symlinked `/etc/hostname`
## cannot redirect the write outside the container). Neither is in 6.0.6 or
## on `stable-6.0` yet; Nixpkgs applies both on top of 7.0.0. They apply
## cleanly to 6.0.6, but are not applied here.
##
## `lxc-net` calls `dnsmasq` and `iptables` (or `nft`) when it starts. They
## are not declared as runtime dependencies here, as Nixpkgs does not:
## whatever enables the service provides them.

import std/[os, strutils]

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/packages/sh
import repro_dsl_stdlib/types/package_result

const
  LxcVersion* = "6.0.6"
  LxcSourceUrl* =
    "https://linuxcontainers.org/downloads/lxc/lxc-" & LxcVersion & ".tar.gz"
  LxcSourceHash* =
    "b0ba4537258d2b848fd07dedb1044dab132de3fb3f1976d240da40a7dee1b8cf"
  LxcSourceRepository* = "https://github.com/lxc/lxc"
  LxcBaseMesonOptions* = [
    "install-init-files=true",
    "install-state-dirs=false",
    "specfile=false",
    "tools-multicall=true",
    "tools=false",
    "init-script=systemd",
    "systemd-unitdir=/usr/lib/systemd/system",
    "distrosysconfdir=default",
    "man=false",
    "apparmor=false",
    "selinux=false",
    "pam-cgroup=false",
    "tests=false",
  ]
  LxcSeccompConfigKey* = "package.lxcSource.seccomp"
  LxcCapabilitiesConfigKey* = "package.lxcSource.capabilities"
  LxcOpensslConfigKey* = "package.lxcSource.openssl"
  LxcDbusConfigKey* = "package.lxcSource.dbus"
  LxcBuildEnv* = [
    ("SOURCE_DATE_EPOCH", "315532800"),
  ]
  LxcNativeBuildDeps* = [
    "meson >=0.61",
    "ninja >=1.10",
    "gcc >=11",
    "pkg-config",
    "sh",
    "coreutils",
    "sed",
    "grep",
    "find",
  ]
  LxcSetuidInstallModePattern* = "install_mode: *\\[?'[^']*[sS]"
    ## An extended regular expression for a Meson `install_mode` whose
    ## permission string carries a setuid or setgid bit (`rwsr-xr-x`,
    ## `rwxr-sr-x`, ...).
  LxcSrcPatches* = [
    # Install `lxc-user-nic` with Meson's default mode instead of 4755.
    "sed -i \"/install_mode: 'rwsr-xr-x'/d\" src/src/lxc/cmd/meson.build",
    # Fail if any `meson.build` still installs a setuid or setgid file.
    # A grep that fails (status 2, or 127 without grep) fails the step too.
    "if grep -rnE \"" & LxcSetuidInstallModePattern &
      "\" --include=meson.build src; then " &
      "echo 'a meson.build still installs a setuid or setgid file' >&2; " &
      "exit 1; elif [ $? -ne 1 ]; then " &
      "echo 'could not search the meson.build files' >&2; exit 1; fi",
  ]
    ## Each entry runs in the recipe's root, where `src/` is the unpacked
    ## release (Meson's build tree is `build/`). The guard is an `if`, not
    ## `! grep`: the patch script runs under `set -e`, which ignores a
    ## negated command's status.
  LxcNoSetidActionId* = "lxcSource.no_setuid_setgid"
  LxcBuildDeps* = [
    "libseccomp >=2.5",
    "libcap >=2.27",
    "openssl >=3",
    "dbus >=1.8",
    "linux-headers >=4.19",
  ]
  LxcRuntimeDeps* = [
    "libseccomp >=2.5",
    "libcap >=2.27",
    "openssl >=3",
    "dbus >=1.8",
  ]

proc lxcShellQuote(value: string): string =
  "'" & value.replace("'", "'\\''") & "'"

proc lxcNoSetidCheckCommand*(installRoot, stamp: string): string =
  ## The shell line that fails, listing them, when any file under
  ## `installRoot` is setuid or setgid, and touches `stamp` otherwise.
  ## Directories are skipped: a setgid directory grants no privilege, and a
  ## new directory inherits the bit from a setgid parent.
  let root = lxcShellQuote(installRoot)
  "set -e; test -d " & root & "; " &
    "found=$(find " & root & " ! -type d -perm /6000 -print); " &
    "if [ -n \"$found\" ]; then " &
    "echo 'setuid or setgid files in the install tree:' >&2; " &
    "printf '%s\\n' \"$found\" >&2; exit 1; fi; " &
    ": > " & lxcShellQuote(stamp)

func lxcMesonOptions*(seccomp: bool = true; capabilities: bool = true;
                      openssl: bool = true; dbus: bool = true): seq[string] =
  ## The Meson options for one setting of the four configurables. Each
  ## feature is spelt out, on or off, so none of them is left to a host
  ## probe (the header lists the two outcomes that still are).
  result = @LxcBaseMesonOptions
  result.add("seccomp=" & $seccomp)
  result.add("capabilities=" & $capabilities)
  result.add("openssl=" & $openssl)
  result.add("dbus=" & $dbus)

proc lxcRequestedMesonOptions*(): seq[string] =
  ## The Meson options for this build's configurables, read through the
  ## key-only reader so a misspelt key fails instead of defaulting.
  lxcMesonOptions(
    seccomp = readConfigurable[bool](LxcSeccompConfigKey),
    capabilities = readConfigurable[bool](LxcCapabilitiesConfigKey),
    openssl = readConfigurable[bool](LxcOpensslConfigKey),
    dbus = readConfigurable[bool](LxcDbusConfigKey))

package lxcSource:
  versions:
    "6.0.6":
      sourceRevision = "v" & LxcVersion
      sourceUrl = LxcSourceUrl
      sourceRepository = LxcSourceRepository

  fetch:
    url: LxcSourceUrl
    sha256: LxcSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## `meson.build` requires Meson 0.61 (`install_symlink`).
    "meson >=0.61"
    "ninja >=1.10"
    "gcc >=11"
    ## Every library below is found through pkg-config.
    "pkg-config"
    ## `meson.build` runs `sh` and requires `date` for the build date.
    "sh"
    "coreutils"
    ## The source patch that drops the setuid install mode, and the check
    ## that nothing installed is setuid or setgid.
    "sed"
    "grep"
    "find"

  buildDeps:
    "libseccomp >=2.5"
    "libcap >=2.27"
    "openssl >=3"
    "dbus >=1.8"
    ## Namespaces, cgroups, seccomp and netlink are used through the
    ## kernel's UAPI headers.
    "linux-headers >=4.19"

  config:
    ## Seccomp policies (`-Dseccomp`), via libseccomp.
    seccomp: bool = true
    ## Capability dropping (`-Dcapabilities`), via libcap.
    capabilities: bool = true
    ## OpenSSL-backed image checksums (`-Dopenssl`).
    openssl: bool = true
    ## systemd cgroup placement over D-Bus (`-Ddbus`).
    dbus: bool = true

  executable lxc:
    ## The multi-call `lxc` binary, installed with `lxc-start`,
    ## `lxc-attach`, `lxc-info` and the other `lxc-*` names linked to it.
    discard

  library libLxc:
    ## `liblxc.so.1`, `lxc/*.h` and `lxc.pc`.
    discard

  build:
    setCurrentOwningPackageOverride("lxcSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = lxcRequestedMesonOptions(),
        wrapMode = "nofallback",
        extraEnv = @LxcBuildEnv,
        srcPatches = @LxcSrcPatches)
      # Nothing is published until the install tree has been checked: the
      # staged artifacts and the install mirror hang off the check instead
      # of `meson install`.
      let stamp = parentDir(pkg.destdir) / "no-setuid-setgid.stamp"
      var checked = pkg
      checked.installEdge = shell(
        command = lxcNoSetidCheckCommand(pkg.destdir, stamp),
        actionId = LxcNoSetidActionId,
        deps = @[pkg.installEdge.id],
        extraInputs = @[pkg.destdir],
        extraOutputs = @[stamp],
        commandStatsId = LxcNoSetidActionId)
      discard checked.executable("lxc")
      discard checked.library("libLxc")
      checked.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libseccomp >=2.5"
    "libcap >=2.27"
    "openssl >=3"
    "dbus >=1.8"
