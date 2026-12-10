## chisel -- a TCP and UDP tunnel transported over HTTP and secured with SSH
## (https://github.com/jpillora/chisel). One `chisel` command runs both the
## server and the client.
##
## ## Why this identity has no arm
##
## For Linux x86_64, upstream's 1.12.0 release
## (https://github.com/jpillora/chisel/releases/tag/v1.12.0) publishes
## `chisel_1.12.0_linux_amd64.gz`, which is one gzip-compressed executable
## and not an archive, plus `.deb`, `.rpm` and `.apk` packages. None of
## these is an archive format the tarball realization reads, so this
## identity names the package and pins no binary. The `.gz` file's SHA-256,
## f3f180f1d93aa72cce4e6386f98cc06569a0146fbd65eb4423cf83e6434bcfe6,
## matches upstream's `chisel_1.12.0_checksums.txt`.
##
## The nixpkgs attribute is `chisel`, but the catalog's pinned nixpkgs
## revision carries 1.11.3, so a Nix arm would realize another version
## under this one's name.

import repro_project_dsl

package chisel:
  discard
