## joe -- JOE, Joe's Own Editor, the WordStar- and Emacs-flavoured terminal
## editor (joe-editor.sourceforge.io).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. This definition
## declares no prebuilt realization: upstream publishes Windows builds only.
## The from-source recipe `packages/source/joe` builds it; otherwise a profile
## naming it is realized from the host (PATH) or reported missing. Nixpkgs
## carries the same program as the attribute `joe`.

import repro_project_dsl

package joe:
  discard
