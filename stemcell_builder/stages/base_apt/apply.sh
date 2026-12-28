#!/usr/bin/env bash

set -e

base_dir=$(readlink -nf $(dirname $0)/../..)
source $base_dir/lib/prelude_apply.bash

mount --bind /sys "$chroot/sys"
add_on_exit "umount $chroot/sys"

# check if current git branch is a tag and use snapshot date from the last commit message in that tag
if [ -n "${BUILD_TIME:-}" ]; then
  # Only the snapshot serves indexes, so it alone decides the package versions.
  # apt checks each .deb against those indexes, so any mirror can serve the files.
  snapshot="http://snapshot.ubuntu.com/ubuntu/${BUILD_TIME}"
  {
    printf '%s\ttype:index\n' "$snapshot"
    printf '%s\ttype:deb\tpriority:1\n' http://archive.ubuntu.com/ubuntu
    printf '%s\ttype:deb\tpriority:2\n' "$snapshot"
  } > "$chroot/etc/apt/build-mirrors.txt"

  cat > "$chroot/etc/apt/sources.list" <<EOS
  deb mirror+file:/etc/apt/build-mirrors.txt $DISTRIB_CODENAME main universe multiverse
  deb mirror+file:/etc/apt/build-mirrors.txt $DISTRIB_CODENAME-updates main universe multiverse
  deb mirror+file:/etc/apt/build-mirrors.txt $DISTRIB_CODENAME-security main universe multiverse
EOS
else
  cat > "$chroot/etc/apt/sources.list" <<EOS
  deb http://archive.ubuntu.com/ubuntu $DISTRIB_CODENAME main universe multiverse
  deb http://archive.ubuntu.com/ubuntu $DISTRIB_CODENAME-updates main universe multiverse
  deb http://security.ubuntu.com/ubuntu $DISTRIB_CODENAME-security main universe multiverse
EOS
fi

cp $assets_dir/etc/apt/apt.conf.d/50unattended-upgrades  $chroot/etc/apt/apt.conf.d/50unattended-upgrades

# Upgrade systemd/upstart first, to prevent it from messing up our stubs and starting daemons anyway
pkg_mgr install systemd

pkg_mgr dist-upgrade

# initscripts messes with /dev/shm -> /run/shm and can create self-referencing symbolic links
# revert /run/shm back to a regular directory (symlinked to by /dev/shm)
rm -rf "$chroot/run/shm"
mkdir -p "$chroot/run/shm"
