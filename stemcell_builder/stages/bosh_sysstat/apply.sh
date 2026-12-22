#!/usr/bin/env bash

set -e

base_dir=$(readlink -nf $(dirname $0)/../..)
source $base_dir/lib/prelude_apply.bash
source $base_dir/lib/prelude_bosh.bash

cp $dir/assets/sysstat $chroot/etc/default/sysstat

# CIS-6.1.3.1: sysstat creates /var/log/sysstat/sa* and sar* using the UMASK in
# /etc/sysstat/sysstat. The package default (0022) yields 0644 files; use 0027
# so they are created as 0640 (no access for "other").
if [ -f $chroot/etc/sysstat/sysstat ]; then
  if grep -q '^UMASK=' $chroot/etc/sysstat/sysstat; then
    sed -i 's/^UMASK=.*/UMASK=0027/' $chroot/etc/sysstat/sysstat
  else
    echo 'UMASK=0027' >> $chroot/etc/sysstat/sysstat
  fi
fi
if [ -d $chroot/var/log/sysstat ]; then
  find $chroot/var/log/sysstat -type f -exec chmod 0640 {} +
fi
