## microsocks -- microsocks, a small multithreaded SOCKS5 server.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The recipe at
## `packages/source/microsocks` realizes it from the upstream release source.
## Upstream publishes no prebuilt binaries, so this definition carries no
## archive realization.

import repro_project_dsl

package microsocks:
  executable microsocks:
    ## The SOCKS5 server (`microsocks -i <listenip> -p <port>`). Without
    ## arguments it listens on 0.0.0.0:1080 and relays for any client; bind
    ## it with `-i` and require credentials with `-u`/`-P` (`-w` exempts
    ## listed addresses).
    discard
