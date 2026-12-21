#!/usr/bin/env bash

set -e

base_dir="$(readlink -nf "$(dirname "$0")"/../..)"

source "$base_dir/lib/prelude_apply.bash"

readonly WALA_RELEASE="2.16.0.2"
readonly WALA_EXPECTED_SHA1="1b572cf08a89b6fbae88d554cfdb87e1d8b178c4"

install_walinuxagent() {
  local tarball="$work/wala.tar.gz"

  curl_five_times "$tarball" "https://github.com/Azure/WALinuxAgent/archive/v${WALA_RELEASE}.tar.gz"
  echo "${WALA_EXPECTED_SHA1}  ${tarball}" | sha1sum -c -
  mv -f "$tarball" "$chroot/tmp/wala.tar.gz"

  run_in_chroot "$chroot" "
    cd /tmp
    tar zxvf wala.tar.gz
    cd WALinuxAgent-${WALA_RELEASE}
    sudo python3 setup.py install --skip-data-files
    cp bin/waagent* /usr/sbin/
    chmod 0755 /usr/sbin/waagent*
    cd /tmp
    sudo rm -fr WALinuxAgent-${WALA_RELEASE}
    rm wala.tar.gz
  "

  mkdir -p "$chroot/var/log/azure" "$chroot/etc/logrotate.d"
  install -m 0644 "$assets_dir/etc/waagent/waagent.conf" "$chroot/etc/waagent.conf"
  install -m 0644 "$assets_dir/etc/waagent/walinuxagent.service" "$chroot/lib/systemd/system/walinuxagent.service"
  install -m 0644 "$assets_dir/etc/logrotate.d/waagent" "$chroot/etc/logrotate.d/waagent"
  run_in_chroot "$chroot" "systemctl enable walinuxagent.service"
}

configure_cloud_init() {
  rm -f "$chroot"/etc/cloud/*.cfg "$chroot"/etc/cloud/cloud.cfg.d/*.cfg
  install -m 0644 "$assets_dir/etc/cloud-init/cloud.cfg" "$chroot/etc/cloud/cloud.cfg"
  install -m 0644 "$assets_dir"/etc/cloud-init/{05-logging,90-azure-apt-sources,90-datasource}.cfg \
    "$chroot/etc/cloud/cloud.cfg.d/"

  # Append cloud-init's rsyslog rule to 50-default.conf so [CLOUDINIT] messages
  # go only to /var/log/cloud-init.log (via "& stop") and not /var/log/syslog,
  # then remove 21-cloudinit.conf so /etc/rsyslog.d only has builder-managed configs.
  cat "$chroot/etc/rsyslog.d/21-cloudinit.conf" >> "$chroot/etc/rsyslog.d/50-default.conf"
  rm -f "$chroot/etc/rsyslog.d/21-cloudinit.conf"
}

install_hyperv_kvp() {
  pkg_mgr install linux-cloud-tools-common linux-cloud-tools-generic
  install -m 0644 "$assets_dir/etc/cloud-init/10-azure-kvp.cfg" "$chroot/etc/cloud/cloud.cfg.d/"
  run_in_chroot "$chroot" "systemctl enable hv-kvp-daemon.service"
}

pkg_mgr install python3 python3-pyasn1 python3-setuptools python3-distro python-is-python3 cloud-init
install_walinuxagent
configure_cloud_init

# Ubuntu only builds linux-cloud-tools-generic (hv_kvp_daemon for the generic kernel) for amd64.
if [ "$(stemcell_target_arch)" == "amd64" ]; then
  install_hyperv_kvp
fi
