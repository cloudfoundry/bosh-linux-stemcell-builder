#!/usr/bin/env bash

set -e

base_dir=$(readlink -nf $(dirname $0)/../..)
source $base_dir/lib/prelude_apply.bash
source $base_dir/lib/prelude_bosh.bash

cp $dir/assets/sysstat $chroot/etc/default/sysstat

# sysstat log files should not be readable by other users
sed "/^UMASK=/d" -i $chroot/etc/sysstat/sysstat
echo 'UMASK=0027' >> $chroot/etc/sysstat/sysstat
if [ -d $chroot/var/log/sysstat ]; then
  find $chroot/var/log/sysstat -type f -exec chmod 0640 {} +
fi
