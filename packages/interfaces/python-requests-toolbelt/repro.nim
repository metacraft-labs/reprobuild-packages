## python-requests-toolbelt -- requests-toolbelt, the utility belt for the
## Python requests library.
##
## requests-toolbelt adds what requests leaves out: the streaming
## `MultipartEncoder` (HTTPie's `--multipart` uploads), user-agent builders,
## adapters and request dumping. It imports `requests`, which the consumer
## supplies (the catalog's `python-requests`). Like the catalog's other
## Python modules, the package's one executable prints the module root a
## consumer puts on `PYTHONPATH`.
##
## Realization: the from-source recipe
## `packages/source/python-requests-toolbelt`. No archive arm: upstream
## publishes only the pure-Python sdist and wheel on PyPI, not a Linux binary.

import repro_project_dsl

package `python-requests-toolbelt`:
  versions:
    "1.0.0":
      sourceRepository = "https://github.com/requests/toolbelt"

  executable `python-requests-toolbelt`:
    discard
