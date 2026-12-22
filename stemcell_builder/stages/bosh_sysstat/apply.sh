#!/usr/bin/env bash

set -e

base_dir=$(readlink -nf $(dirname $0)/../..)
source $base_dir/lib/prelude_apply.bash
source $base_dir/lib/prelude_bosh.bash

cp $dir/assets/sysstat $chroot/etc/default/sysstat

# sysstat log files should not be readable by other users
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
