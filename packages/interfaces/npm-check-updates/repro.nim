## npm-check-updates -- finds newer versions of a project's npm dependencies
## than its `package.json` allows, and upgrades the ranges.
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. It declares
## no realization here: the source recipe under
## `packages/source/npm-check-updates` builds it, and the nixpkgs attribute
## of the same name is `npm-check-updates`. Upstream publishes it only as an
## npm package of platform-neutral JavaScript, so no Linux binary archive is
## pinned.

import repro_project_dsl

package `npm-check-updates`:
  discard
