## python-pysocks -- PySocks, the SOCKS4/SOCKS5/HTTP proxy client for Python.
##
## PySocks provides the `socks` module, a drop-in `socket` replacement that
## tunnels connections through a proxy, and `sockshandler` for `urllib`.
## requests and urllib3 load it for `socks4://` and `socks5://` proxy URLs
## (their `socks` extra), which is how HTTPie supports SOCKS proxies. Like the
## catalog's other Python modules, the package's one executable prints the
## module root a consumer puts on `PYTHONPATH`.
##
## Realization: the from-source recipe `packages/source/python-pysocks`.
## No archive arm: upstream publishes only the pure-Python sdist and wheel on
## PyPI, not a Linux binary.

import repro_project_dsl

package `python-pysocks`:
  versions:
    "1.7.1":
      sourceRepository = "https://github.com/Anorov/PySocks"

  executable `python-pysocks`:
    discard
