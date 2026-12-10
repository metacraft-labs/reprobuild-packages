## jless -- a command-line pager and viewer for JSON data
## (PaulJuliusMartinez/jless).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere.
##
## Version 0.9.0, upstream's newest release.
##
## Linux x86_64 is upstream's `jless-v0.9.0-x86_64-unknown-linux-gnu.zip`,
## which holds a single `jless` at its root, so nothing is stripped. It is
## the only Linux x86_64 asset upstream publishes, and it is NOT static: it
## needs glibc 2.34 or newer and the host's `libxcb.so.1`,
## `libxcb-render.so.0`, `libxcb-shape.so.0` and `libxcb-xfixes.so.0` (read
## off its dynamic section). On a host without them, the source recipe
## `packages/source/jless`, which builds the same release against the
## catalog's libxcb, is the realization to use.
##
## The SHA-256 below was computed over the asset downloaded on 2026-12-10.
## Upstream publishes no checksum file of its own for it.

import repro_project_dsl

const
  JlessVersion = "0.9.0"
  JlessBase = "https://github.com/PaulJuliusMartinez/jless/releases/download/v" &
    JlessVersion & "/jless-v" & JlessVersion & "-"

package jless:
  provisioning:
    tarball url = JlessBase & "x86_64-unknown-linux-gnu.zip",
      sha256 = "a1e0eb63ef347adc649989ac5c7d2dc896df6d494622b953c86e3a248e733a93",
      archiveType = "zip",
      executablePath = "jless",
      packageId = "jless@" & JlessVersion,
      cpu = "x86_64",
      os = "linux",
      lockIdentity = "tarball:jless@" & JlessVersion &
        ":linux-x86_64:sha256:a1e0eb63ef347adc649989ac5c7d2dc896df6d494622b953c86e3a248e733a93"
