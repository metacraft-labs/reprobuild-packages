## html-xml-utils -- the W3C's HTML-XML-utils: small filters that parse,
## query and rewrite HTML and XML from the command line (`hxselect` picks
## elements with a CSS selector, `hxnormalize` pretty-prints, `hxpipe` and
## `hxunpipe` turn a document into a line-oriented stream and back,
## `hxwls` lists the links, ...).
##
## The canonical identity of the package, so that profiles, data files and
## provisioning contributions name it the same way everywhere. Upstream
## (https://www.w3.org/Tools/HTML-XML-utils/) publishes source releases
## only, no binaries, so this definition carries no archive realization;
## `packages/source/html-xml-utils` builds it from the 8.8 release. nixpkgs
## packages it under the same name.
##
## The commands below are upstream's `bin_PROGRAMS` and `bin_SCRIPTS`
## (`Makefile.am`), the whole set a build installs.

import repro_project_dsl

package `html-xml-utils`:
  executable hxaddid:
    discard
  executable hxcite:
    discard
  executable `hxcite-mkbib`:
    discard
  executable hxclean:
    discard
  executable hxcopy:
    discard
  executable hxcount:
    discard
  executable hxextract:
    discard
  executable hxincl:
    discard
  executable hxindex:
    discard
  executable hxmkbib:
    discard
  executable hxmultitoc:
    discard
  executable hxname2id:
    discard
  executable hxnormalize:
    discard
  executable hxnsxml:
    discard
  executable hxnum:
    discard
  executable hxpipe:
    discard
  executable hxprintlinks:
    discard
  executable hxprune:
    discard
  executable hxref:
    discard
  executable hxremove:
    discard
  executable hxselect:
    discard
  executable hxtabletrans:
    discard
  executable hxtoc:
    discard
  executable hxuncdata:
    discard
  executable hxunent:
    discard
  executable hxunpipe:
    discard
  executable hxunxmlns:
    discard
  executable hxwls:
    discard
  executable hxxmlns:
    discard
  executable xml2asc:
    discard
  executable asc2xml:
    discard
