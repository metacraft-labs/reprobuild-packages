## dropbear -- Dropbear, a small SSH server and client for rescue systems,
## initramfs images and memory-constrained hosts.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## (https://matt.ucc.asn.au/dropbear/dropbear.html) publishes source tarballs
## only, no binaries, so this definition declares no archive realization.
## `packages/source/dropbear` builds it from the release tarball.
##
## The programs are upstream's default set: the server, its client, the host
## key generator and the key converter to and from OpenSSH's format.

import repro_project_dsl

package dropbear:
  executable dropbear:
    ## The SSH server (`sbin/dropbear`).
    discard

  executable dbclient:
    ## The SSH client.
    discard

  executable dropbearkey:
    ## Generates host and user keys.
    discard

  executable dropbearconvert:
    ## Converts keys between Dropbear's and OpenSSH's formats.
    discard
