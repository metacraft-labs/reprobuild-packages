## ``hunspell-dictionaries`` -- the LibreOffice dictionaries set 26.8.3.1:
## Hunspell spelling dictionaries for about 80 language variants, ``hyph_*``
## hyphenation patterns (read by ``hyphen``) and ``th_*`` thesauri (read by
## ``mythes``), in 67 per-language directories.
##
## Data only. Upstream's ``dictionaries/Makefile`` needs LibreOffice's gbuild
## tree, so the recipe replaces it with a small one (``DictionariesMakefile``
## below) that does what LibreOffice's own packaging does plus a Unix
## install:
##
##   * ``all`` writes each thesaurus's ``.idx`` index from its ``.dat``
##     (the tarball ships none; LibreOffice generates them at build time)
##     with ``th_gen_idx.pl`` from the catalog's ``mythes``;
##   * ``install`` copies every selected language directory, licence and
##     readme files included, to ``share/hunspell-dictionaries/<dir>/``, and
##     links each file under the names other software searches:
##     ``share/hunspell/<name>.{dic,aff}``, ``share/hyphen/hyph_*.dic`` and
##     ``share/mythes/*.{dat,idx}`` (the directories Fedora and Debian use).
##
## Options (``config:``), after Nixpkgs, which offers each dictionary as its
## own attribute (``hunspellDicts.<lang>``, ``hyphenDicts.<lang>``):
## ``languages`` is ``all`` or a comma-separated list of the directory names
## in ``DictionaryDirectories``; ``hyphenation`` and ``thesaurus`` (both on)
## keep or drop those two kinds of file. Spack has no dictionary packages,
## and no Nixpkgs package installs this tarball whole: Nixpkgs builds 17 of
## its Hunspell dictionaries and its hyphenation dictionaries from the same
## LibreOffice dictionaries repository, one directory at a time, and ships
## no thesaurus data.
##
## Licences differ per directory; ``DictionaryLicences`` records them (a
## summary; the licence and readme files installed with each directory are
## the authoritative text).
##
## Digest: the SHA-256 that download.documentfoundation.org publishes for
## the tarball (``<url>.sha256``), which the bytes downloaded when this
## recipe was written (2026-12-10) matched.
##
## Build verification: built in the cloud sandbox (V2) only if the commit
## that adds this recipe says so; otherwise not built.

import std/[os, strutils]

import repro_project_dsl
import repro_dsl_stdlib/constructors
import repro_dsl_stdlib/types/package_result

const
  HunspellDictionariesVersion* = "26.8.3.1"
  HunspellDictionariesSourceUrl* =
    "https://download.documentfoundation.org/libreoffice/src/26.8.3/" &
      "libreoffice-dictionaries-" & HunspellDictionariesVersion & ".tar.xz"
  HunspellDictionariesSourceHash* =
    "62652a9ff21dc04f76042c72034d6920db9b054d56b4fa72151d031daaa92164"
  HunspellDictionariesSourceRepository* =
    "https://git.libreoffice.org/dictionaries"

  DictionaryDirectories* = [
    "af_ZA", "an_ES", "ar", "as_IN", "be_BY", "bg_BG", "bn_BD", "bo",
    "br_FR", "bs_BA", "ca", "ckb", "cs_CZ", "da_DK", "de", "el_GR", "en",
    "eo", "es", "et_EE", "fa_IR", "fr_FR", "gd_GB", "gl", "gu_IN", "gug",
    "he_IL", "hi_IN", "hr_HR", "hu_HU", "id", "is", "it_IT", "kmr_Latn",
    "kn_IN", "ko_KR", "lo_LA", "lt_LT", "lv_LV", "mn_MN", "mr_IN", "ne_NP",
    "nl_NL", "no", "oc_FR", "or_IN", "pa_IN", "pl_PL", "pt_BR", "pt_PT",
    "ro", "ru_RU", "sa_IN", "si_LK", "sk_SK", "sl_SI", "sq_AL", "sr",
    "sv_SE", "sw_TZ", "ta_IN", "te_IN", "th_TH", "tr_TR", "uk_UA", "vi",
    "zu_ZA",
  ]
    ## The language directories of `dictionaries/` in this release.

  DictionaryLicences* = [
    ("af_ZA", "LGPL (some word lists public domain)"),
    ("an_ES", "MPL-1.1 / GPL-3.0+ / LGPL-3.0+"),
    ("ar", "GPL-2.0+ / LGPL-2.1+ / MPL-1.1"),
    ("as_IN", "GPL-3.0"),
    ("be_BY", "CC-BY-SA-4.0 or LGPL-3.0"),
    ("bg_BG", "GPL-2.0 (see COPYING and the readme files)"),
    ("bn_BD", "GPL-2.0"),
    ("bo", "CC0-1.0"),
    ("br_FR", "LGPL"),
    ("bs_BA", "GPL-2.0+ / LGPL-2.1+ / MPL-1.1+"),
    ("ca", "spelling and hyphenation LGPL-2.1+ / GPL; thesaurus CC-BY-4.0"),
    ("ckb", "CC-BY-SA-4.0"),
    ("cs_CZ", "spelling GPL; hyphenation see README_en.txt"),
    ("da_DK", "GPL-2.0 / LGPL-2.1 / MPL-1.1"),
    ("de", "spelling GPL-2.0 / GPL-3.0; hyphenation LGPL-2.0+; " &
      "thesaurus LGPL-2.1+"),
    ("el_GR", "MPL-1.1 / GPL-2.0 / LGPL-2.1; hyphenation GPL"),
    ("en", "SCOWL permissive / public domain (US, CA, AU), LGPL (GB, ZA); " &
      "thesaurus WordNet licence; see README_*.txt"),
    ("eo", "GPL-3.0"),
    ("es", "GPL-3.0+ / LGPL-3.0+ / MPL-1.1+"),
    ("et_EE", "LGPL and the EKI licence; see README_et_EE.txt"),
    ("fa_IR", "Apache-2.0"),
    ("fr_FR", "spelling MPL-2.0; hyphenation and thesaurus LGPL-2.1+"),
    ("gd_GB", "GPL-3.0+"),
    ("gl", "spelling and hyphenation GPL-3.0; thesaurus see COPYING_th_gl"),
    ("gu_IN", "GPL"),
    ("gug", "thesaurus GFDL-1.2; see description.xml"),
    ("he_IL", "AGPL-3.0+"),
    ("hi_IN", "GPL"),
    ("hr_HR", "GPL-2.0 / LGPL-2.1 / MPL-1.1; hyphenation LGPL"),
    ("hu_HU", "MPL-2.0 / LGPL-3.0+ (also MPL / GPL / LGPL)"),
    ("id", "LGPL-3.0+ (LICENSE-dict, LICENSE-thes)"),
    ("is", "CC-BY-SA-3.0 / CC-BY-4.0 (license.txt)"),
    ("it_IT", "spelling GPL-3.0; hyphenation LGPL"),
    ("kmr_Latn", "GPL-3.0 / LGPL-2.1 / MPL-1.1"),
    ("kn_IN", "GPL-2.0+"),
    ("ko_KR", "GPL-3.0"),
    ("lo_LA", "LGPL"),
    ("lt_LT", "BSD-style (COPYING)"),
    ("lv_LV", "LGPL-2.1+"),
    ("mn_MN", "hyphenation LPPL-1.3+; see README_mn_MN.txt"),
    ("mr_IN", "GPL (COPYING)"),
    ("ne_NP", "LGPL-2.1"),
    ("nl_NL", "BSD-3-Clause and/or CC-BY-3.0 (OpenTaal)"),
    ("no", "GPL-2.0 (COPYING)"),
    ("oc_FR", "GPL-2.0+"),
    ("or_IN", "no licence file; hyphenation patterns state LGPL in their " &
      "header"),
    ("pa_IN", "no licence file; hyphenation patterns state LGPL-3.0+ in " &
      "their header"),
    ("pl_PL", "GPL-2.0 / LGPL-2.1 / MPL-1.1 / Apache-2.0 / CC-BY-4.0"),
    ("pt_BR", "LGPL-3.0 / MPL (see license-thes.readme)"),
    ("pt_PT", "GPL-2.0 / LGPL-2.1 / MPL-1.1"),
    ("ro", "GPL / LGPL / MPL (COPYING.*)"),
    ("ru_RU", "MPL-1.1 / GPL / LGPL; hyphenation LGPL-2.1; thesaurus see " &
      "README_thes"),
    ("sa_IN", "no licence file; hyphenation patterns state LGPL in their " &
      "header"),
    ("si_LK", "GPL-3.0"),
    ("sk_SK", "spelling GPL; thesaurus MIT-style (LICENSE.txt)"),
    ("sl_SI", "GPL / LGPL (README_*)"),
    ("sq_AL", "GPL-2.0+; hyphenation MPL-2.0"),
    ("sr", "LGPL-3.0+ / MPL-2.0+ / GPL; hyphenation LGPL-2.1+"),
    ("sv_SE", "spelling LGPL-3.0; others MPL / LGPL-3.0+"),
    ("sw_TZ", "LGPL"),
    ("ta_IN", "MPL (COPYING)"),
    ("te_IN", "GPL-2.0+"),
    ("th_TH", "LGPL / LPPL-1.3+ / CC0 (README_*)"),
    ("tr_TR", "MPL-2.0"),
    ("uk_UA", "GPL-2.0+ / MPL (README_*)"),
    ("vi", "GPL-2.0"),
    ("zu_ZA", "no licence file; hyphenation patterns state LGPL in their " &
      "header"),
  ]

  DictionariesMakefile* = """
# Install rules for the LibreOffice dictionaries, written by the reprobuild
# recipe: upstream's Makefile needs LibreOffice's gbuild tree.
LANGUAGES = all
HYPHENATION = yes
THESAURUS = yes
PERL = perl
TH_GEN_IDX = th_gen_idx.pl
datadir = /usr/share

all:
	set -e; if [ "$(THESAURUS)" = yes ]; then \
	  gen="$$(command -v $(TH_GEN_IDX))"; \
	  find . -name '*.dat' | LC_ALL=C sort | while read -r dat; do \
	    $(PERL) "$$gen" -o "$${dat%.dat}.idx" < "$$dat"; \
	  done; \
	fi

install: all
	set -e; root="$(DESTDIR)$(datadir)"; \
	mkdir -p "$$root/hunspell-dictionaries" "$$root/hunspell"; \
	for dir in $$(find . -mindepth 1 -maxdepth 1 -type d ! -name '.*' \
	    ! -name util -printf '%f\n' | LC_ALL=C sort); do \
	  case "$(LANGUAGES)" in all) ;; \
	    *) case ",$(LANGUAGES)," in *",$$dir,"*) ;; *) continue ;; esac ;; \
	  esac; \
	  cp -R "$$dir" "$$root/hunspell-dictionaries/"; \
	done; \
	cd "$$root/hunspell-dictionaries"; \
	if [ "$(HYPHENATION)" = yes ]; then mkdir -p ../hyphen; \
	else find . -name 'hyph*.dic' -delete; fi; \
	if [ "$(THESAURUS)" = yes ]; then mkdir -p ../mythes; \
	else find . \( -name '*.dat' -o -name '*.idx' \) -delete; fi; \
	find . -name '*.aff' | LC_ALL=C sort | while read -r f; do \
	  f="$${f#./}"; base="$${f##*/}"; base="$${base%.aff}"; \
	  [ -f "$${f%.aff}.dic" ] || continue; \
	  ln -sf "../hunspell-dictionaries/$$f" "../hunspell/$$base.aff"; \
	  ln -sf "../hunspell-dictionaries/$${f%.aff}.dic" \
	    "../hunspell/$$base.dic"; \
	done; \
	find . -name 'hyph*.dic' | LC_ALL=C sort | while read -r f; do \
	  f="$${f#./}"; ln -sf "../hunspell-dictionaries/$$f" "../hyphen/$${f##*/}"; \
	done; \
	find . \( -name '*.dat' -o -name '*.idx' \) | LC_ALL=C sort | \
	while read -r f; do \
	  f="$${f#./}"; ln -sf "../hunspell-dictionaries/$$f" "../mythes/$${f##*/}"; \
	done
"""

  DictionariesMakefilePatch* =
    "printf '%s' " & quoteShell(DictionariesMakefile) &
      " > src/dictionaries/Makefile"

  HunspellDictionariesNativeBuildDeps* = [
    "make",
    "find",
    "sort",
    "cp",
    "ln",
    "mkdir",
    "perl >=5.32",
    "mythes >=1.2",
  ]

proc dictionariesMakeVars*(languages: string;
                           hyphenation, thesaurus: bool): seq[string] =
  ## The `make` variables for one choice of the three options. Refuses a
  ## language directory this release does not have.
  let wanted = languages.strip()
  if wanted != "all":
    if wanted.len == 0:
      raise newException(ValueError,
        "hunspell-dictionaries: languages is empty; use \"all\" or a " &
        "comma-separated list of dictionary directories")
    for name in wanted.split(','):
      if name.strip() notin DictionaryDirectories:
        raise newException(ValueError,
          "hunspell-dictionaries: no dictionary directory '" & name.strip() &
          "' in LibreOffice dictionaries " & HunspellDictionariesVersion)
  result = @[
    "LANGUAGES=" & wanted.replace(" ", ""),
    "HYPHENATION=" & (if hyphenation: "yes" else: "no"),
    "THESAURUS=" & (if thesaurus: "yes" else: "no"),
  ]

package hunspellDictionariesSource:
  versions:
    "26.8.3.1":
      sourceRevision = "libreoffice-" & HunspellDictionariesVersion
      sourceUrl = HunspellDictionariesSourceUrl
      sourceRepository = HunspellDictionariesSourceRepository

  fetch:
    url: HunspellDictionariesSourceUrl
    sha256: HunspellDictionariesSourceHash
    extractStrip: 1

  nativeBuildDeps:
    "make"
    ## The install rule walks, copies and links the language directories.
    "find"
    "sort"
    "cp"
    "ln"
    "mkdir"
    ## `th_gen_idx.pl` (from mythes, run with perl) writes each thesaurus
    ## index.
    "perl >=5.32"
    "mythes >=1.2"

  buildDeps:
    discard

  config:
    ## `all`, or a comma-separated list of dictionary directories
    ## (for example `en,de,fr_FR`).
    languages: string = "all"
    ## Install the `hyph_*.dic` hyphenation patterns.
    hyphenation: bool = true
    ## Install the thesauri and their generated indexes.
    thesaurus: bool = true

  files hunspellDictionaries:
    ## `share/hunspell-dictionaries/<dir>/`, with links under
    ## `share/hunspell`, `share/hyphen` and `share/mythes`.
    discard

  build:
    setCurrentOwningPackageOverride("hunspellDictionariesSource")
    try:
      let pkg = autotools_package(
        srcDir = "./src/dictionaries",
        configureOptions = dictionariesMakeVars(
          readConfigurable[string]("package.hunspellDictionariesSource.languages"),
          readConfigurable[bool]("package.hunspellDictionariesSource.hyphenation"),
          readConfigurable[bool]("package.hunspellDictionariesSource.thesaurus")),
        skipConfigure = true,
        srcPatches = @[DictionariesMakefilePatch])
      pkg.installTreeMirror()
    finally:
      clearCurrentOwningPackageOverride()

  runtimeDeps:
    discard
