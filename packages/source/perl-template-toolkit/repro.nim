## perl-template-toolkit -- Template Toolkit 3.106, the template processing
## system, published as a module tree for `perl-with-modules`.
##
## freecell-solver generates C sources from Template Toolkit templates
## while it builds. The recipe publishes the distribution's pure-Perl
## `lib/` tree with `packages/source/perl_module_tree.nim`, whose header
## says why it copies rather than running `Makefile.PL`. 3.106 is
## upstream's newest release.
##
## Built in the cloud sandbox (V2):
## `repro build packages/source/perl-template-toolkit` (PATH tool profile;
## AppConfig from its catalog source recipe) published the tree that
## `perl-template-toolkit` prints, in which `Template/Config.pm` sets `$STASH`
## to `Template::Stash`. The `perl-with-modules` assembled from it loads
## Template 3.106 from its own library and renders a template with that stash.
##
## Digest: the SHA-256 is the one the author's `CHECKSUMS` file on CPAN
## (`authors/id/T/TO/TODDR/CHECKSUMS`) and metacpan's release record give,
## and Nixpkgs pins the same. The bytes downloaded from `cpan.metacpan.org`
## hash to it. The PGP signature on `CHECKSUMS` was not checked.
##
## ## The stash
##
## Template Toolkit's stash, the object that resolves `a.b.c` in a
## template, comes in a pure-Perl form (`Template::Stash`) and an optional
## compiled one (`Template::Stash::XS`, under `xs/`), which upstream says
## runs templates about twice as fast. `Makefile.PL` builds the XS stash and
## makes it the default unless it is given `TT_XS_ENABLE=n` or
## `TT_XS_DEFAULT=n`; it records the default by rewriting the `$STASH`
## line of `lib/Template/Config.pm`. The shipped `Config.pm` names the XS
## stash, so a copy of `lib/` as it is could not run a template:
## `Template->new` would fail to load the XS stash, which a copy does not
## build.
##
## This recipe publishes the pure-Perl stash and makes it the default,
## which is what upstream's `TT_XS_ENABLE=n` install produces: the build
## rewrites that one `$STASH` line as `Makefile.PL` would, and fails if the
## line is not there exactly once. The difference from Nixpkgs and Spack,
## which build the XS stash with upstream's defaults, is speed only; the
## solvers render their templates once per build.
## `lib/Template/Stash/XS.pm` stays in the tree, as in an install without
## the XS stash, and still fails to load if a program asks for it by name.
##
## Run-time requirements (`META.json`): AppConfig 1.56 is the
## `runtimeDeps:`. File::Spec, File::Temp and Scalar::Util are in Perl
## 5.40.0's core. The distribution's programs (`tpage`, `ttree`) are not
## published: no consumer runs them.
##
## Prior art: Nixpkgs `perlPackages.TemplateToolkit` 3.106
## (`pkgs/top-level/perl-packages.nix`, read at nixpkgs
## 52b65942f98289713f78f55a5c07b160c53c3fb4) runs `Makefile.PL` with no
## `TT_*` arguments and the test suite with CGI and Test::LeakTrace. Spack
## `perl-template-toolkit` 3.101
## (`repos/spack_repo/builtin/packages/perl_template_toolkit/package.py`,
## spack-packages a3731131727fcdd7d2df21d5f87c4205d1546ff0) passes
## `TT_QUIET=y TT_ACCEPT=y`, which only silence the prompts. Neither
## exposes the stash choice as an option, so none is offered here either.

import std/os

import repro_project_dsl

import ../perl_module_tree

const
  PerlTemplateToolkitVersion* = "3.106"
  PerlTemplateToolkitSourceUrl* =
    "https://cpan.metacpan.org/authors/id/T/TO/TODDR/" &
    "Template-Toolkit-3.106.tar.gz"
  PerlTemplateToolkitSourceHash* =
    "c7474050be80201f1fb55f0a569b9c0ab6c1c3f0cebbd7e601bda9b4046eec85"
  PerlTemplateToolkitSourceRepository* = "https://github.com/abw/Template2"
  PerlTemplateToolkitEntryModules* = [
    "Template.pm",
    "Template/Config.pm",
    "Template/Stash.pm",
  ]
  PerlTemplateToolkitNativeBuildDeps* = [
    "sh",
    "find",
    "rm",
    "mkdir",
    "cp",
    "chmod",
    "grep",
    "sed",
  ]
  TemplateConfigXsStashLine* = "$STASH     = 'Template::Stash::XS';"
    ## The line of the shipped `lib/Template/Config.pm` that makes the XS
    ## stash the default.
  TemplateConfigPerlStashLine* = "$STASH     = 'Template::Stash';"
    ## The same line as `Makefile.PL` writes it for `TT_XS_DEFAULT=n`.

proc pureStashDefaultCommand*(): string =
  ## Rewrites the published `Template/Config.pm` to make the pure-Perl
  ## stash the default (see the header). Refuses a file in which the line
  ## to rewrite does not appear exactly once, and checks the result.
  "set -e; CONFIG=\"$out/" & PerlModuleLibDir & "/Template/Config.pm\"; " &
    "count=$(grep -Fxc " & quoteShell(TemplateConfigXsStashLine) &
    " \"$CONFIG\" || true); " &
    "if [ \"$count\" != 1 ]; then printf '%s\\n' " &
    "'perl-template-toolkit: Template/Config.pm does not name the XS " &
    "stash in the one line this recipe rewrites' >&2; exit 1; fi; " &
    "sed -i \"s/^[\\$]STASH     = 'Template::Stash::XS';\\$/" &
    "\\$STASH     = 'Template::Stash';/\" \"$CONFIG\"; " &
    "grep -Fxq " & quoteShell(TemplateConfigPerlStashLine) & " \"$CONFIG\""

package perlTemplateToolkitSource:
  versions:
    "3.106":
      sourceRevision = "v3.106"
      sourceUrl = PerlTemplateToolkitSourceUrl
      sourceRepository = PerlTemplateToolkitSourceRepository

  fetch:
    url: PerlTemplateToolkitSourceUrl
    sha256: PerlTemplateToolkitSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "sh"
    "find"
    "rm"
    "mkdir"
    "cp"
    "chmod"
    ## The stash default is rewritten with these.
    "grep"
    "sed"

  buildDeps:
    discard

  executable `perl-template-toolkit`:
    ## Prints the directory that holds `Template.pm`.
    build:
      perlModuleTree("perl-template-toolkit", PerlTemplateToolkitEntryModules)
      shell pureStashDefaultCommand()

  runtimeDeps:
    "perl-appconfig"
