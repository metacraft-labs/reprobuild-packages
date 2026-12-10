## proxychains-ng -- proxychains-ng, which forces a program's connections
## through SOCKS and HTTP proxies.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The recipe at
## `packages/source/proxychains-ng` realizes it from the upstream release
## source. Upstream publishes no prebuilt Linux binaries, so this definition
## carries no archive realization.

import repro_project_dsl

package `proxychains-ng`:
  executable proxychains4:
    ## The launcher: `proxychains4 [-q] [-f config] <program> [args]`.
    discard

  executable proxychains4Daemon:
    ## `proxychains4-daemon`, the remote-DNS helper.
    discard

  library libproxychains4:
    ## `libproxychains4.so`, the library the launcher preloads.
    discard
