## edid-decode built from the v4l-utils release that carries it.
##
## edid-decode decodes the EDID, DisplayID and CTA-861 data a display
## reports -- from `/sys/class/drm/*/edid`, a file or standard input -- into
## readable text, and checks it for conformance. Built against the kernel's
## `<linux/i2c-dev.h>`, it can also read a monitor's EDID over DDC itself
## (`--i2c-adapter`, through the stock `i2c-dev` module).
##
## Source: edid-decode moved into v4l-utils in November 2024; its former
## standalone repository now holds only a README pointing there, and it never
## published releases. Its latest release is therefore the one in v4l-utils
## 1.32.0. Upstream publishes a detached OpenPGP signature beside the tarball
## and no checksum file, so the SHA-256 below was computed over the bytes
## downloaded on 2026-12-10, after the signature verified against the
## release manager's key (Gregor Jasny,
## `05D0169C26E41593418129DF199A64FADFB500FF`). It equals the hash Nixpkgs
## records for v4l-utils 1.32.0.
##
## Build: upstream's Meson project (C and C++; edid-decode compiles as
## gnu++11). v4l-utils has no option that builds edid-decode alone, so
## before `meson setup` the recipe prunes the project to it:
## `utils/meson.build` keeps only `subdir('edid-decode')` and sets
## `ir_bpf_enabled = false`, as the root project does when the utilities are
## off, and the root `meson.build` drops the v4l libraries, the contrib tools
## and the translations. `meson install` then installs exactly `bin/edid-decode` and
## its man page. The feature options that remain are turned off, so the
## configure needs only the toolchain, Meson's required `bash`, `grep` and
## `perl`, and the kernel headers. Nixpkgs ships edid-decode inside its
## v4l-utils package; its `withUtils` (on) is what builds it, and its
## `withGUI` and `withBPF` choose tools this recipe prunes. Spack has neither
## package.
##
## Built in the cloud sandbox (V2) on 2026-12-10, with `repro build` taking
## its tools from PATH, the kernel headers from their source recipe and
## Meson 1.6.1 from its release tarball. That Meson realization runs
## `meson.py` with `python3` from PATH, which this recipe does not declare,
## so for that run `python3` was added to the native dependencies.
## `edid-decode --version` reports 1.32.0, and the program decodes the Dell
## P2415Q EDID in upstream's test data (manufacturer `DEL`, model 41150,
## product name `DELL P2415Q`) from a file and from standard input.

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  EdidDecodeVersion* = "1.32.0"
    ## The v4l-utils release; `edid-decode --version` reports it.
  EdidDecodeSourceUrl* =
    "https://linuxtv.org/downloads/v4l-utils/v4l-utils-" &
      EdidDecodeVersion & ".tar.xz"
  EdidDecodeSourceHash* =
    "6828828a17775526eb93fb258a9294d1d1073d633c344dd71ecd4e7a1ffb7dfc"
  EdidDecodeSourceRepository* = "https://git.linuxtv.org/v4l-utils.git"
  EdidDecodePrunePatches* = [
    # The root project without the v4l libraries, contrib tools and
    # translations. Each deletion is idempotent.
    """sed -i -e "/^subdir('libdvbv5-po')$/d" -e "/^subdir('v4l-utils-po')$/d" -e "/^subdir('lib')$/d" -e "/^    subdir('contrib')$/d" src/meson.build""",
    # `utils/` reduced to edid-decode. The keytable tool normally sets
    # `ir_bpf_enabled`, which the root summary reads.
    """printf "ir_bpf_enabled = false\nsubdir('edid-decode')\n" > src/utils/meson.build""",
  ]
  EdidDecodeMesonOptions* = [
    "jpeg=disabled",
    "libdvbv5=disabled",
    "bpf=disabled",
    "gconv=disabled",
    "qv4l2=disabled",
    "qvidcap=disabled",
    "v4l2-tracer=disabled",
    "doxygen-doc=disabled",
    "v4l-plugins=false",
    "v4l-wrappers=false",
  ]
  EdidDecodeNativeBuildDeps* = [
    "sh",
    "sed",
    "meson >=0.60",
    "ninja >=1.10",
    "gcc >=11",
    "bash",
    "grep",
    "perl",
    "linux-headers",
  ]

package edidDecodeSource:
  versions:
    "1.32.0":
      sourceRevision = "v4l-utils-" & EdidDecodeVersion
      sourceUrl = EdidDecodeSourceUrl
      sourceRepository = EdidDecodeSourceRepository

  fetch:
    url: EdidDecodeSourceUrl
    sha256: EdidDecodeSourceHash
    extractStrip: 1

  nativeBuildDeps:
    ## The pruning patches run under `sh -c`.
    "sh"
    "sed"
    ## `meson_version : '>= 0.60'`.
    "meson >=0.60"
    "ninja >=1.10"
    ## The project declares C and C++; edid-decode itself is C++.
    "gcc >=11"
    ## The root `meson.build` requires all three with `find_program`.
    "bash"
    "grep"
    "perl"
    ## `<linux/i2c-dev.h>` turns on the DDC reader (`ddc.cpp`).
    "linux-headers"

  config:
    discard

  executable `edid-decode`:
    discard

  build:
    setCurrentOwningPackageOverride("edidDecodeSource")
    try:
      let pkg = meson_package(
        srcDir = "./src",
        configureOptions = @EdidDecodeMesonOptions,
        srcPatches = @EdidDecodePrunePatches)
      discard pkg.executable("edid-decode")
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
