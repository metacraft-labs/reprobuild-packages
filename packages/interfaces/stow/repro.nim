## stow -- GNU Stow, the symlink farm manager
## (https://www.gnu.org/software/stow/).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It publishes
## two commands: `stow`, which links the files of a package directory into a
## target tree (dotfiles into `$HOME`, or `/usr/local/stow/<pkg>` into
## `/usr/local`) and removes those links again, and `chkstow`, which reports
## stray and broken links in a target tree.
##
## ## Realizations
##
## `packages/source/stow` builds 2.4.1 from the GNU release tarball with the
## catalog's Perl. Upstream publishes source tarballs only, so no `tarball`
## arm is declared.

import repro_project_dsl

package stow:
  executable stow:
    discard
  executable chkstow:
    discard
