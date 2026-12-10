## tidy-html5 -- HTML Tidy (htacg/tidy-html5): checks HTML for errors,
## reports them, and rewrites the markup cleaned up and indented.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Its command
## is `tidy`; nixpkgs packages it as `html-tidy`, Homebrew as `tidy-html5`.
##
## Upstream's Linux x86_64 builds of 5.8.0 are a `.deb` and an `.rpm` only
## (https://binaries.html-tidy.org/), not an archive the tarball
## realization unpacks, so this definition carries no archive realization;
## `packages/source/tidy-html5` builds it from the 5.8.0 tag, together with
## the `libtidy` library the command is built on.

import repro_project_dsl

package `tidy-html5`:
  executable tidy:
    discard
