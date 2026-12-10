## lzop -- lzop, the fast file compressor built on the LZO library.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## the `lzop` command, whose gzip-like interface trades compression ratio
## for speed. The Linux kernel build can compress the kernel image and the
## initramfs with it.
##
## Upstream publishes source releases only, so this definition declares no
## archive realization. The source recipe `packages/source/lzop` builds it;
## without that, a profile naming it is realized from the host (PATH) or
## reported missing.

import repro_project_dsl

package lzop:
  executable lzop:
    discard
