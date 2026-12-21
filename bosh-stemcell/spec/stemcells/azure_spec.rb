require "spec_helper"
require "json"
require "bosh/stemcell/arch"

describe "Azure Stemcell", stemcell_image: true do
  context "installed by system_parameters" do
    describe file("/var/vcap/bosh/etc/infrastructure") do
      its(:content) { should include("azure") }
    end
  end

  context "installed by bosh_disable_password_authentication" do
    describe "disallows password authentication" do
      subject { file("/etc/ssh/sshd_config") }
      its(:content) { should match(/^PasswordAuthentication no$/) }
    end
  end

  context "udf module should be enabled" do
    describe file("/etc/modprobe.d/blacklist.conf") do
      its(:content) { should_not match "install udf /bin/true" }
    end
  end

  context "installed by bosh_azure_agent_settings", {
    exclude_on_alicloud: true,
    exclude_on_aws: true,
    exclude_on_google: true,
    exclude_on_vcloud: true,
    exclude_on_vsphere: true,
    exclude_on_warden: true,
    exclude_on_openstack: true,
    exclude_on_softlayer: true
  } do
    describe file("/var/vcap/bosh/agent.json") do
      it { should be_valid_json_file }
      its(:content) { should include('"Type": "File"') }
      its(:content) { should include('"MetaDataPath": ""') }
      its(:content) { should include('"UserDataPath": "/var/lib/cloud/instance/user-data.txt"') }
      its(:content) { should include('"SettingsPath": "/var/lib/cloud/instance/user-data.txt"') }
      its(:content) { should include('"UseServerName": true') }
      its(:content) { should include('"DevicePathResolutionType": "scsi"') }
      its(:content) { should include('"CreatePartitionIfNoEphemeralDisk": true') }
      its(:content) { should include('"PartitionerType": "parted"') }
      its(:content) { should include('"UseMonitIptablesFirewall": true') }
    end
  end

  context "cloud-init Azure APT mirror configuration" do
    describe file("/etc/cloud/cloud.cfg.d/90-azure-apt-sources.cfg") do
      it { should be_file }
      its(:content) { should include("http://azure.archive.ubuntu.com/ubuntu/") }
    end

    describe file("/etc/cloud/cloud.cfg") do
      it { should be_file }
      its(:content) { should include("apt-configure") }
    end
  end

  context "installed by system_azure_network", {
    exclude_on_alicloud: true,
    exclude_on_aws: true,
    exclude_on_google: true,
    exclude_on_vcloud: true,
    exclude_on_vsphere: true,
    exclude_on_warden: true,
    exclude_on_openstack: true,
    exclude_on_softlayer: true
  } do
    describe "SR-IOV VF udev rules" do
      subject { file("/etc/udev/rules.d/10-azure-sriov-unmanaged.rules") }

      it { should be_mode(0o644) }
      it { should be_owned_by("root") }

      its(:content) { should match(/SUBSYSTEM=="net"/) }
      its(:content) { should match(/ATTR\{flags\}=="0x\?\[89ABCDEF\]\*"/) }
      its(:content) { should match(/ENV\{AZURE_UNMANAGED_SRIOV\}="1"/) }
      its(:content) { should match(/ENV\{ID_NET_MANAGED_BY\}="unmanaged"/) }
      its(:content) { should match(/ENV\{NM_UNMANAGED\}="1"/) }
      its(:content) { should match(/ATTR\{ifalias\}="sriov-vf"/) }
    end

    describe "systemd network configuration for unmanaged SR-IOV devices" do
      subject { file("/etc/systemd/network/01-azure-sriov-unmanaged.network") }

      it { should be_mode(0o644) }
      it { should be_owned_by("root") }

      its(:content) { should match(/\[Match\]/) }
      its(:content) { should match(/Property=AZURE_UNMANAGED_SRIOV=1/) }
      its(:content) { should match(/\[Link\]/) }
      its(:content) { should match(/Unmanaged=yes/) }
    end
  end

  context "installed by system_azure_init", {
    exclude_on_alicloud: true,
    exclude_on_aws: true,
    exclude_on_google: true,
    exclude_on_vcloud: true,
    exclude_on_vsphere: true,
    exclude_on_warden: true,
    exclude_on_openstack: true,
    exclude_on_softlayer: true
  } do
    let(:cloud_init_config) do
      result = command("python3 -c 'import json, sys; from cloudinit import util; print(json.dumps(util.read_conf_with_confd(sys.argv[1])))' /etc/cloud/cloud.cfg")
      expect(result.exit_status).to eq(0), result.stderr
      JSON.parse(result.stdout)
    end

    describe "Hyper-V KVP" do
      if Bosh::Stemcell::Arch.x86_64?
        it "installs and enables the Hyper-V KVP daemon" do
          expect(command("which hv_kvp_daemon").exit_status).to eq(0)
          expect(service("hv-kvp-daemon")).to be_enabled
        end

        it "enables cloud-init Hyper-V KVP telemetry reporting" do
          expect(cloud_init_config.dig("reporting", "telemetry", "type")).to eq("hyperv")
        end
      else
        it "does not install or enable the Hyper-V KVP daemon" do
          expect(command("which hv_kvp_daemon").exit_status).not_to eq(0)
          expect(service("hv-kvp-daemon")).not_to be_enabled
        end

        it "disables cloud-init Hyper-V KVP telemetry reporting" do
          expect(cloud_init_config.dig("reporting", "telemetry", "type")).not_to eq("hyperv")
        end
      end
    end

    describe "cloud-init configuration" do
      it "configures Azure as the primary datasource" do
        expect(cloud_init_config["datasource_list"]).to eq(["Azure", "None"])
      end

      it "routes cloud-init syslog output to /var/log/cloud-init.log without duplicating to syslog" do
        rsyslog_default = file("/etc/rsyslog.d/50-default.conf").content
        expect(rsyslog_default).to match(%r{^:syslogtag, isequal, "\[CLOUDINIT\]" /var/log/cloud-init\.log$})
        expect(rsyslog_default).to match(/^& stop$/)
        expect(file("/etc/rsyslog.d/21-cloudinit.conf")).not_to be_file
      end
    end

    describe "WALinuxAgent" do
      it "installs the waagent binary and log directory" do
        expect(file("/usr/sbin/waagent")).to be_executable
        expect(file("/var/log/azure")).to be_directory
      end

      it "configures and enables the walinuxagent service" do
        expect(file("/etc/waagent.conf")).to be_owned_by("root")

        service_unit = file("/lib/systemd/system/walinuxagent.service")
        expect(service_unit).to be_mode(0o644)
        expect(service_unit).to be_owned_by("root")

        expect(service("walinuxagent")).to be_enabled
      end

      it "configures log rotation for /var/log/waagent.log" do
        logrotate_conf = file("/etc/logrotate.d/waagent")
        expect(logrotate_conf).to be_file
        expect(logrotate_conf.content).to include("/var/log/waagent.log")
      end
    end
  end
end
