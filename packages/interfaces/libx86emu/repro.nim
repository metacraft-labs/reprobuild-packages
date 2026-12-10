## libx86emu -- libx86emu, the x86 real-mode emulation library.
##
## hwinfo links it to run video BIOS calls when it probes monitors and
## framebuffers on x86. The canonical identity of the package, so that
## profiles, data files and provisioning contributions name it the same way
## everywhere. Upstream publishes no binaries; the source recipe
## `packages/source/libx86emu` builds the shared library and its header. The
## nixpkgs attribute of the same library is `libx86emu`.

import repro_project_dsl

package libx86emu:
  discard
