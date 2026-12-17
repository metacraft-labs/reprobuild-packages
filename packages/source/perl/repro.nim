## Perl runtime built from the official CPAN source release.
##
## Several source-built packages install operational Perl helpers. The
## complete install mirror keeps those scripts on a source-built
## interpreter and includes Perl's core module tree.

import repro_project_dsl
import repro_dsl_stdlib/types

import ../launcher_root

const PerlLauncher* = @["#!/bin/sh"] &
  launcherRootLines("perl", "PERL_ROOT", "..", "bin/perl.real") &
  searchPathLines("LD_LIBRARY_PATH", "$PERL_ROOT/lib") &
  searchPathLines("PERL5LIB", "$PERL_ROOT/lib/perl5/5.40.0:" &
    "$PERL_ROOT/lib/perl5/5.40.0/x86_64-linux") &
  @["exec \"$PERL_ROOT/bin/perl.real\" \"$@\""]
  ## `bin/perl`: finds the package tree from its own resolved path, refuses
  ## to run without the real interpreter there, and passes the caller's
  ## `LD_LIBRARY_PATH` and `PERL5LIB` on without their empty entries.

package perlSource:
  versions:
    "5.40.0":
      sourceRevision = "v5.40.0"
      sourceUrl = "https://www.cpan.org/src/5.0/perl-5.40.0.tar.gz"
      sourceRepository = "https://github.com/Perl/perl5"

  fetch:
    url: "https://www.cpan.org/src/5.0/perl-5.40.0.tar.gz"
    sha256: "c740348f357396327a9795d3e8323bafd0fe8a5c7835fc1cbaba0cc8dfe7161f"
    extractStrip: 1

  nativeBuildDeps:
    "make"
    "gcc >=11"
    # The launcher, run by the build's check, resolves its own path.
    "readlink"

  buildDeps:
    "linux-headers >=4.19"
    "libxcrypt"

  executable perl:
    build:
      # Compile FHS paths into Perl, install through DESTDIR, then expose
      # the resulting tree at the custom convention's output root.
      #
      # Configure looks for libraries only where the build's compiler does.
      # Perl's Linux hints otherwise ask /usr/bin/gcc whenever it exists,
      # and Configure adds /usr/local and /usr/lib; on a host with libgdbm
      # or libdb there, Configure links them into its test programs and
      # stops ("I can't compile the test program"), or links the host's
      # copies into Perl. The hints name -Dplibpth as the override for
      # this; Nixpkgs drops the same system directories with its
      # no-sys-dirs patch. -U empties the /usr/local include and library
      # paths (Configure ignores an empty -D symbol=).
      shell "libdirs=\"$(LANG=C LC_ALL=C gcc -print-search-dirs | sed -n 's/^libraries: =//p' | tr ':' '\\n' | grep -v gcc | sed 's:/$::' | tr '\\n' ' ')\" && ./Configure -des -Dcc=gcc -Dprefix=/usr -Dvendorprefix=/usr -Dsiteprefix=/usr -Duseshrplib -Dman1dir=none -Dman3dir=none -Dplibpth=\"$libdirs\" -Dlibpth=\"$libdirs\" -Uloclibpth= -Ulocincpth="
      shell "echo \"d_perl_lc_all_uses_name_value_pairs='define'\" >> config.sh && sh config_h.SH"
      shell "make -j8"
      shell "rm -rf \"$out/stage\" && make DESTDIR=\"$out/stage\" install"
      shell "cp -a \"$out/stage/usr/.\" \"$out/\" && rm -rf \"$out/stage\""
      shell "ln -sf perl5/5.40.0/x86_64-linux/CORE/libperl.so \"$out/lib/libperl.so\""
      shell "mv \"$out/bin/perl\" \"$out/bin/perl.real\" && " &
        writeScriptCommand(PerlLauncher, "\"$out/bin/perl\"") &
        " && chmod 0755 \"$out/bin/perl\""
      shell "\"$out/bin/perl\" -Mstrict -e 'print qq(source-perl-ok\\n)'"

  runtimeDeps:
    ## The launcher resolves its own path with `readlink`.
    "readlink"
