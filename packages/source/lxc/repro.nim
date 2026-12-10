## LXC, from the 6.0 long-term-support series, built from its release tarball.
##
## LXC is the userspace interface to the kernel's containment features:
## namespaces, cgroups, seccomp, capabilities and AppArmor/SELinux
## profiles. It installs `liblxc`, the `lxc-*` commands that drive it
## (`lxc-start`, `lxc-attach`, `lxc-info`, ...), the setuid-free helpers
## (`lxc-user-nic`, `lxc-usernsexec`, `lxc-monitord`), and the `lxc-net`
## service that gives containers a NAT bridge. Android container runtimes on
## Linux start and attach to their container through these commands.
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
## Python recipes use.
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

import repro_project_dsl
import repro_dsl_stdlib/constructors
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
  ]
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

func lxcMesonOptions*(seccomp: bool = true; capabilities: bool = true;
                      openssl: bool = true; dbus: bool = true): seq[string] =
  ## The Meson options for one setting of the four configurables. Each
  ## feature is spelt out, on or off, so none is left to a host probe.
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
        extraEnv = @LxcBuildEnv)
      discard pkg.executable("lxc")
      discard pkg.library("libLxc")
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    "libseccomp >=2.5"
    "libcap >=2.27"
    "openssl >=3"
    "dbus >=1.8"
