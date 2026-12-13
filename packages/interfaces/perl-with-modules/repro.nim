## perl-with-modules -- Perl with Moo, Path::Tiny and Template Toolkit, and
## the CPAN distributions they need, in its library, for build-time code
## generators.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It assembles
## the catalog's Perl and CPAN distribution recipes and has no upstream
## release of its own, so no archive is pinned. The from-source realization
## is `packages/source/perl-with-modules`.

import repro_project_dsl

package `perl-with-modules`:
  executable `perl-with-modules`:
    discard
