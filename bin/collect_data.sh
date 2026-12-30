#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-or-later
# set -x

#######################################################################
set -eu
export LANG=C.utf8
export PATH="/usr/sbin:/usr/bin:/sbin:/bin"

if [[ "$(whoami)" != "root" ]]; then
  echo " you must be root" >&2
  exit 1
fi

tmpfile=$(mktemp /tmp/$(basename $0)_XXXXXX.tmp)

# sam_: bashrc meson hook
#
sort -u ~tinderbox/img/*/var/tmp/sam.txt |
  ansifilter >$tmpfile
chmod a+r $tmpfile
mv $tmpfile ~tinderbox/img/sam.txt

# xgqt: big package size
#
cat <<EOF >$tmpfile
# needed space under /var/tmp/portage in GiB, sorted desc
# different values are related to USE flags, -g, +test etc.
#
EOF

find ~tinderbox/img/*/var/tmp/big_packages.txt -ignore_readdir_race ! -wholename '*_test*' -exec cat {} + |
  LC_ALL=$LANG perl -wane '
    chomp;
    next if ($#F != 2);
    my $u = $F[1];                 # unit (string)
    next unless ($u =~ m/GiB/);
    my $s = $F[0];                 # size (integer)
    my $p = $F[2];                 # package (string)
    $h{$p}->{$s} = 1 if ($s >= 4.0);

    END {
      foreach my $p (sort keys %h) {
        printf "%-50s ", $p;
        foreach my $s (sort { $b <=> $a } keys %{$h{$p}}) {
          printf "%7.1f", $s;
        }
        print "\n";
      }
    }' >>$tmpfile
chmod a+r $tmpfile
mv $tmpfile ~tinderbox/img/big_packages.txt

# sam_ + flow
#
{
  if [[ ${1-} == "reset" ]]; then
    find ~tinderbox/img/*/var/db/pkg/ -mindepth 3 -maxdepth 3 -ignore_readdir_race -path '*-MERGING-*' -prune -o -name "NEEDED.ELF.2"
  else
    echo ~tinderbox/img/needed.ELF.2.txt
    find ~tinderbox/run/*/var/db/pkg/ -mindepth 3 -maxdepth 3 -ignore_readdir_race -path '*-MERGING-*' -prune -o -name "NEEDED.ELF.2" -cmin -65
  fi
} 2>/dev/null |
  grep -v "\-MERGING-" |
  xargs -r cat |
  sort -u >$tmpfile
chmod a+r $tmpfile
mv $tmpfile ~tinderbox/img/needed.ELF.2.txt

{
  if [[ ${1-} == "reset" ]]; then
    find ~tinderbox/img/*/var/db/pkg/ -mindepth 3 -maxdepth 3 -ignore_readdir_race -path '*-MERGING-*' -prune -o -name "NEEDED" -print0 |
      xargs -0 -r grep -H . |
      sed -e 's,^/home/tinderbox/.*/.*/var/db/pkg/,,' -e 's,/NEEDED:, ,'
  else
    cat ~tinderbox/img/needed.txt
    find ~tinderbox/run/*/var/db/pkg/ -mindepth 3 -maxdepth 3 -ignore_readdir_race -path '*-MERGING-*' -prune -o -name "NEEDED" -cmin -65 -print0 |
      xargs -0 -r grep -H . |
      sed -e 's,^/home/tinderbox/.*/.*/var/db/pkg/,,' -e 's,/NEEDED:, ,'
  fi
} 2>/dev/null |
  grep -v "\-MERGING-" |
  sort -u >$tmpfile
chmod a+r $tmpfile
mv $tmpfile ~tinderbox/img/needed.txt
