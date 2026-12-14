## nimsuggest -- Nim's IDE query server (definitions, completions and
## diagnostics for an editor): the compiler's front end run as a service.
##
## The canonical identity of the package. This definition declares no
## release-archive realization. nimsuggest is the compiler's front end, so
## it must match the compiler a project is built with. The catalog builds it
## from the tree of its Nim fork (metacraft-labs/nim 2.3.1, the ``nim-fork``
## recipe's), by ``packages/source/nimsuggest``, and the fork publishes no
## release archives. Upstream's Nim release archives are not used here: each
## is a whole Nim prefix of another release, and all of its ``bin/``
## (``nim``, ``nimble``, ``atlas``, ``testament`` and more) would reach PATH
## with this one command. A profile naming ``nimsuggest`` is realized from
## source, or from the host (PATH).
##
## Relation to the standard library's ``nim`` package: its release-archive
## realizations of Nim 2.2.10 also offer a ``nimsuggest`` command
## (``extraExecutable``). The identities do not collide: that command
## belongs to the package ``nim``, and no package of the standard library is
## named ``nimsuggest``. But a profile holding both packages has two
## ``nimsuggest`` commands, of two different compilers, and prefix order
## picks one: use this package with the fork compiler, not with the standard
## library's ``nim``.

import repro_project_dsl

package nimsuggest:
  discard
