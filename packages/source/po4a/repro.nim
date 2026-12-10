## po4a ("PO for anything"), which keeps translations of documentation
## (man pages, POD, AsciiDoc, Markdown, Texinfo, YAML, ...) in gettext PO
## files: `po4a`, `po4a-gettextize`, `po4a-updatepo`, `po4a-translate`,
## `po4a-normalize`, `msguntypot`, `po4a-display-man` and `po4a-display-pod`.
##
## * Source: https://github.com/mquinson/po4a/releases/download/v0.74/po4a-0.74.tar.gz
##   (0.74, upstream's latest release; it is not on CPAN).
## * sha256: computed from the bytes downloaded here; upstream publishes no
##   checksum or signature for the release asset. Nixpkgs pins the same
##   digest.
## * Patch: `patches/gettext-1.0-msginit-compat.patch`, from Nixpkgs: gettext
##   1.0 (the catalog's version) makes `msginit` merge into an existing
##   output file, so `po4a` removes the empty placeholder first.
## * Build: Module::Build through `perl_module_support`, building only the
##   `code` action. Upstream's default `build` action also builds the man
##   pages and the translated message catalogs, which needs gettext tools,
##   `xsltproc` and DocBook stylesheets; the recipe leaves documentation
##   out, as the catalog's Perl recipes do, so po4a prints its messages in
##   English.
## * Modules: Pod::Parser, YAML::Tiny and Syntax::Keyword::Try are required
##   by the formats that load them unconditionally (Syntax::Keyword::Try is
##   missing from po4a's own metadata); Locale::gettext, Text::WrapI18N and
##   Unicode::LineBreak are what po4a recommends. SGMLS (the `sgml` format)
##   and Term::ReadKey (terminal width) are not packaged; Nixpkgs also
##   leaves Term::ReadKey out.
## * Tests: off by default (`runTests`). `perl Build test` needs OpenSP's
##   `onsgmls` with the DocBook SGML DTD and TeX's `kpsewhich`, which the
##   catalog does not provide; Nixpkgs runs them with those inputs.
## * Prior art, read at nixpkgs 1a5e5c2a30e7c62bc8cc726cb05629cb754cb346:
##   `pkgs/development/perl-modules/Po4a` (0.74: the msginit patch above;
##   ModuleBuild, gettext, libxml2, libxslt, DocBook and OpenSP to build;
##   propagates LocaleGettext, TextWrapI18N, SGMLSpm, UnicodeLineBreak,
##   PodParser, YAMLTiny and SyntaxKeywordTry; builds the full
##   documentation; tests on except on musl and Darwin). Spack
##   (spack-packages 852af93548689ecc6a27fe971c923e68eb613e81) has no po4a.
## * Verification: built in the cloud sandbox (V2), with the dev shell's
##   `perl` 5.42.

import repro_project_dsl

import ../perl_module_support
import ../source_recipe_paths

const
  Po4aModuleDeps* = ["perl-locale-gettext", "perl-text-wrapi18n",
    "perl-unicode-linebreak", "perl-pod-parser", "perl-yaml-tiny",
    "perl-syntax-keyword-try"]
    ## The catalog Perl distributions po4a loads at run time.
  Po4aBuildModuleDeps* = ["perl-module-build"]

package po4aSource:
  versions:
    "0.74":
      sourceRevision = "v0.74"
      sourceUrl = "https://github.com/mquinson/po4a/releases/download/v0.74/po4a-0.74.tar.gz"
      sourceRepository = "https://github.com/mquinson/po4a"

  fetch:
    url: "https://github.com/mquinson/po4a/releases/download/v0.74/po4a-0.74.tar.gz"
    sha256: "25fc323f2ba37bbd48c3af0ebf49952644b0e468261f98633e91219a838fe7c2"
    extractStrip: 1

  nativeBuildDeps:
    "perl >=5.40"
    "patch"
    "sh"
    "mkdir"
    "rm"
    "find"
    "cat"
    "chmod"
    "mv"
    "cp"
    "perl-module-build"
    "perl-locale-gettext"
    "perl-text-wrapi18n"
    "perl-unicode-linebreak"
    "perl-pod-parser"
    "perl-yaml-tiny"
    "perl-syntax-keyword-try"

  config:
    ## Run `perl Build test` after the build (Nixpkgs `doCheck`). Off by
    ## default: the suite needs OpenSP and TeX, which the catalog lacks.
    runTests: bool = false

  executable po4a:
    build:
      perlDistribution("",
        tool = pbtModuleBuild,
        moduleDeps = Po4aModuleDeps,
        buildModuleDeps = Po4aBuildModuleDeps,
        buildTarget = "code",
        runTests = readConfigurable[bool]("package.po4aSource.runTests"),
        prepareCommands = [perlPatchCommand(sourcePackagePath(
          "po4a", "patches", "gettext-1.0-msginit-compat.patch"))])

  executable `po4a-gettextize`:
    discard

  executable `po4a-updatepo`:
    discard

  executable `po4a-translate`:
    discard

  executable `po4a-normalize`:
    discard

  executable msguntypot:
    discard

  runtimeDeps:
    "perl >=5.40"
    "gettext"
    "sh"
    "cat"
    "dirname"
    "perl-locale-gettext"
    "perl-text-wrapi18n"
    "perl-unicode-linebreak"
    "perl-pod-parser"
    "perl-yaml-tiny"
    "perl-syntax-keyword-try"
