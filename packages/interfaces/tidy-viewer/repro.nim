## tidy-viewer -- a CSV pretty printer (alexhallam/tv): prints the head of a
## CSV, TSV or Parquet file as an aligned, colored table. The command is
## `tidy-viewer`; upstream suggests aliasing it to `tv`.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The source
## recipe `packages/source/tidy-viewer` builds 1.8.93 from its crates.io
## crate.
##
## ## Why there is no release-archive arm
##
## The only Linux x86_64 binary upstream publishes for 1.8.93,
## `tidy-viewer-1.8.93.tgz` (and the same build as a `.deb` and an `.rpm`), is
## a glibc build: dynamically linked against `libc.so.6` (GLIBC_2.34),
## `libm.so.6` and `libgcc_s.so.1` through the `/lib64/ld-linux-x86-64.so.2`
## interpreter. This catalog pins static builds where it pins Linux release
## binaries, so that the binary runs whatever the host's libc and loader
## path, and upstream publishes no static (musl) build. The package is
## realized from its source recipe instead.

import repro_project_dsl

package `tidy-viewer`:
  discard
