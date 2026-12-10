## adw-gtk3 -- the libadwaita look (light and dark) as a GTK 3 theme, so
## GTK 3 applications match GTK 4 / libadwaita ones.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no realization yet: a profile naming it is realized from the host
## or reported missing. Its stylesheets are written for the Sass module
## system and compiled with Dart Sass (`sass`), which LibSass and sassc do
## not implement, so a source recipe waits for a Dart Sass package. Upstream
## also uploads the compiled theme as a release asset (theme data, not a
## Linux x86_64 binary), which is not pinned here. The Nix contribution
## catalog (reprobuild-nix-packages) can map the nixpkgs attribute `adw-gtk3`
## to this name.

import repro_project_dsl

package `adw-gtk3`:
  discard
