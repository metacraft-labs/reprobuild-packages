## 3proxy -- 3proxy, a small proxy server suite: HTTP, SOCKS, port mappers
## and a TLS SNI proxy, run as services of one daemon or as standalone
## programs.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. `3proxy` is
## not a Nim identifier, so the name is written as a string; the DSL derives
## the package's Nim identifiers from it. The recipe at
## `packages/source/3proxy` realizes it from the upstream source release.
## Upstream publishes Linux x86_64 builds only as .deb and .rpm packages, so
## this definition carries no archive realization.

import repro_project_dsl

package "3proxy":
  executable "3proxy":
    ## The daemon, driven by a configuration file (`3proxy <config>`).
    discard

  executable "3proxy_crypt":
    ## Hashes a password for the configuration's `users` lines.
    discard

  executable "3proxy_proxy":
    ## The standalone HTTP proxy service.
    discard

  executable "3proxy_socks":
    ## The standalone SOCKS 4/5 proxy service.
    discard

  executable "3proxy_tcppm":
    ## The standalone TCP port mapper.
    discard

  executable "3proxy_udppm":
    ## The standalone UDP port mapper.
    discard

  executable "3proxy_tlspr":
    ## The standalone TLS proxy that routes by SNI.
    discard
