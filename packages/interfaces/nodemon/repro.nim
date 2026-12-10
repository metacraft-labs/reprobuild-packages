## nodemon -- restarts a Node.js program when the files it watches change
## (remy/nodemon).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no realization yet: a profile naming it is realized from the host
## (PATH) or reported missing. Upstream publishes no executables, only the npm
## package `nodemon` (3.1.14 is the newest release), which runs on Node.js
## with ten runtime dependencies. nixpkgs carries it as the attribute
## `nodemon`.

import repro_project_dsl

package nodemon:
  discard
