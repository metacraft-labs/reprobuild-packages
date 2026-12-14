## nimgrep -- Nim's grep and search-and-replace tool (PEG and Perl
## regular expressions, Nim-style identifier matching).
##
## The canonical identity of the package. This definition declares no
## release-archive realization. nimgrep is a program of the compiler's tree,
## like nimsuggest and nimpretty. The catalog builds it from the tree of its
## Nim fork (metacraft-labs/nim 2.3.1, the ``nim-fork`` recipe's), by
## ``packages/source/nimgrep``, and the fork publishes no release archives.
## Upstream's Nim release archives are not used here: each is a whole Nim
## prefix of another release, and all of its ``bin/`` (``nim``, ``nimble``,
## ``atlas``, ``testament`` and more) would reach PATH with this one
## command. A profile naming ``nimgrep`` is realized from source, or from
## the host (PATH).
##
## Relation to the standard library's ``nim`` package: its release-archive
## realizations of Nim 2.2.10 also offer a ``nimgrep`` command
## (``extraExecutable``). The identities do not collide: that command
## belongs to the package ``nim``, and no package of the standard library is
## named ``nimgrep``. But a profile holding both packages has two
## ``nimgrep`` commands, of two different compilers, and prefix order picks
## one: use this package with the fork compiler, not with the standard
## library's ``nim``.

import repro_project_dsl

package nimgrep:
  discard
