#!/usr/bin/env bash
# SPDX-FileCopyrightText: CloudFoundry.org Foundation, Inc.
#
# SPDX-License-Identifier: Apache-2.0

set -e

dir=$(dirname "$0")
base_dir=$(readlink -nf "$dir/../..")
assets_dir="$dir"/assets
# shellcheck source=../../lib/prelude_apply.bash
source "$base_dir/lib/prelude_apply.bash"

chroot="$base_dir/../../work/work/chroot"

# On GDC the BOSH agent only receives its settings once the GDC guest agent is
# running, and the guest agent is started after multi-user.target. rsyslog's
# ExecStartPre (wait_for_var_log_to_be_mounted, from the rsyslog_config stage)
# blocks until the agent has mounted /var/log, so the implicit
# "multi-user.target After=rsyslog.service" ordering creates a boot cycle that
# is only broken by rsyslog's start timeout. Drop that implicit ordering on GDC.
install -D -m 0644 \
  "$assets_dir/10-gdch-boot-ordering.conf" \
  "$chroot/etc/systemd/system/rsyslog.service.d/10-gdch-boot-ordering.conf"
