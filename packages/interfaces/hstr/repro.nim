## hstr -- HSTR (HiSTory Recall), the shell history search box for bash and
## zsh.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. The
## from-source realization is the recipe under `packages/source/hstr`;
## otherwise a profile naming the package is realized from the host (PATH)
## or reported missing.
##
## No archive realization is declared. Upstream does attach a Linux x86_64
## binary to its releases (`hstr-3.3.0-bin-64b.tgz`), but it is built on
## Ubuntu 24.04 and loads that system's `libreadline.so.8`,
## `libncursesw.so.6` and the separate `libtinfo.so.6` at run time. A
## system without those exact libraries cannot start it, and the catalog's
## ncurses names its terminfo library `libtinfow`.

import repro_project_dsl

package hstr:
  discard
