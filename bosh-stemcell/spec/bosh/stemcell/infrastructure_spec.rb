require "spec_helper"
require "bosh/stemcell/infrastructure"

module Bosh::Stemcell
  describe Infrastructure do
    describe ".for" do
      it "returns the correct infrastructure" do
        expect(Infrastructure.for("openstack")).to be_an(Infrastructure::OpenStack)
        expect(Infrastructure.for("aws")).to be_an(Infrastructure::Aws)
        expect(Infrastructure.for("google")).to be_an(Infrastructure::Google)
        expect(Infrastructure.for(Infrastructure::Gdch::NAME)).to be_an(Infrastructure::Gdch)
        expect(Infrastructure.for("vsphere")).to be_a(Infrastructure::Vsphere)
        expect(Infrastructure.for("warden")).to be_a(Infrastructure::Warden)
        expect(Infrastructure.for("azure")).to be_a(Infrastructure::Azure)
        expect(Infrastructure.for("cloudstack")).to be_a(Infrastructure::CloudStack)
        expect(Infrastructure.for("null")).to be_an(Infrastructure::NullInfrastructure)
      end

      it "raises for unknown infrastructures" do
        expect {
          Infrastructure.for("BAD_INFRASTRUCTURE")
        }.to raise_error(ArgumentError, /invalid infrastructure: BAD_INFRASTRUCTURE/)
      end
    end
  end

  describe Infrastructure::Base do
    it "requires a name, hypervisor, disk_formats, default_disk_size, stemcell_formats" do
      expect {
        Infrastructure::Base.new
      }.to raise_error ArgumentError, "missing keywords: :name, :hypervisor, :disk_formats, :default_disk_size, :stemcell_formats"
    end

    it "defaults to no additional cloud properties" do
      infrastructure = Infrastructure::Base.new(
        name: "foo",
        hypervisor: "xen",
        default_disk_size: 1024,
        disk_formats: [],
        stemcell_formats: []
      )
      expect(infrastructure.additional_cloud_properties).to eq({})
    end

    describe "#additional_cloud_properties_for" do
      it "falls back to additional_cloud_properties" do
        infrastructure = Infrastructure::Base.new(
          name: "foo",
          hypervisor: "xen",
          default_disk_size: 1024,
          disk_formats: [],
          stemcell_formats: []
        )
        allow(infrastructure).to receive(:additional_cloud_properties).and_return({"key" => "value"})

        expect(infrastructure.additional_cloud_properties_for("amd64")).to eq({"key" => "value"})
        expect(infrastructure.additional_cloud_properties_for("arm64")).to eq({"key" => "value"})
      end
    end

    describe "#architecture_name" do
      subject(:infrastructure) do
        Infrastructure::Base.new(
          name: "foo",
          hypervisor: "xen",
          default_disk_size: 1024,
          disk_formats: [],
          stemcell_formats: []
        )
      end

      it "maps amd64 to x86_64" do
        expect(infrastructure.architecture_name("amd64")).to eq("x86_64")
      end

      it "maps arm64 to aarch64" do
        expect(infrastructure.architecture_name("arm64")).to eq("aarch64")
      end

      it "raises for an unsupported architecture rather than mislabeling it" do
        expect { infrastructure.architecture_name("riscv64") }
          .to raise_error(ArgumentError, /Unsupported stemcell architecture: riscv64/)
      end
    end
  end

  describe Infrastructure::NullInfrastructure do
    it "has the correct name" do
      expect(subject.name).to eq("null")
    end

    it "has a null hypervisor" do
      expect(subject.hypervisor).to eq("null")
    end

    it "has an impossible default disk size" do
      expect(subject.default_disk_size).to eq(-1)
    end

    it "has empty disk formats" do
      expect(subject.disk_formats).to eq([])
    end

    it "has empty stemcell formats" do
      expect(subject.stemcell_formats).to eq([])
    end

    it "is comparable to other infrastructures" do
      expect(subject).to eq(Infrastructure.for("null"))

      expect(subject).to_not eq(Infrastructure.for("openstack"))
      expect(subject).to_not eq(Infrastructure.for("aws"))
      expect(subject).to_not eq(Infrastructure.for("vsphere"))
      expect(subject).to_not eq(Infrastructure.for("azure"))
    end

    it "defaults to no additional cloud properties" do
      expect(subject.additional_cloud_properties).to eq({})
    end
  end

  describe Infrastructure::Aws do
    its(:name) { should eq("aws") }
    its(:hypervisor) { should eq("xen") }
    its(:default_disk_size) { should eq(5120) }
    its(:disk_formats) { should eq(["raw"]) }
    its(:stemcell_formats) { should eq(["aws-raw"]) }

    it { should eq Infrastructure.for("aws") }
    it { should_not eq Infrastructure.for("openstack") }

    it "has aws specific additional cloud properties" do
      expect(subject.additional_cloud_properties).to eq({"root_device_name" => "/dev/sda1", "boot_mode" => "uefi-preferred"})
    end

    describe "#architecture_name" do
      it "maps amd64 to x86_64" do
        expect(subject.architecture_name("amd64")).to eq("x86_64")
      end

      # EC2 RegisterImage accepts "arm64" but not "aarch64".
      it "maps arm64 to arm64" do
        expect(subject.architecture_name("arm64")).to eq("arm64")
      end

      it "raises for an unsupported architecture" do
        expect { subject.architecture_name("riscv64") }
          .to raise_error(ArgumentError, /Unsupported stemcell architecture: riscv64/)
      end
    end
  end

  describe Infrastructure::Alicloud do
    its(:name) { should eq("alicloud") }
    its(:hypervisor) { should eq("kvm") }
    its(:default_disk_size) { should eq(5120) }
    its(:disk_formats) { should eq(["raw"]) }
    its(:stemcell_formats) { should eq(["alicloud-raw"]) }

    it { should eq Infrastructure.for("alicloud") }
    it { should_not eq Infrastructure.for("aws") }

    it "has alicloud specific additional cloud properties" do
      expect(subject.additional_cloud_properties).to eq({
        "root_device_name" => "/dev/vda1",
        "nvme_support" => "supported"
      })
    end
  end

  describe Infrastructure::Google do
    its(:name) { should eq("google") }
    its(:hypervisor) { should eq("kvm") }
    its(:default_disk_size) { should eq(5120) }
    its(:disk_formats) { should eq(["rawdisk"]) }
    its(:stemcell_formats) { should eq(["google-rawdisk"]) }

    it { should eq Infrastructure.for("google") }
    it { should_not eq Infrastructure.for("openstack") }

    it "has google specific additional cloud properties" do
      expect(subject.additional_cloud_properties).to eq({"root_device_name" => "/dev/sda1"})
    end
  end

  describe Infrastructure::Gdch do
    its(:name) { should eq(Infrastructure::Gdch::NAME) }
    its(:hypervisor) { should eq("kvm") }
    its(:default_disk_size) { should eq(5120) }
    its(:disk_formats) { should eq(["rawdisk"]) }
    its(:stemcell_formats) { should eq([Infrastructure::Gdch::STEMCELL_FORMAT]) }

    it { should eq Infrastructure.for(Infrastructure::Gdch::NAME) }
    it { should_not eq Infrastructure.for("google") }

    it "has gdch specific additional cloud properties" do
      expect(subject.additional_cloud_properties).to eq({
        "root_device_name" => "/dev/sda1",
        "os_version" => "noble",
        "boot_mode" => "uefi-preferred"
      })
    end
  end

  describe Infrastructure::OpenStack do
    its(:name) { should eq("openstack") }
    its(:hypervisor) { should eq("kvm") }
    its(:default_disk_size) { should eq(5120) }
    its(:disk_formats) { should eq(["qcow2", "raw"]) }
    its(:stemcell_formats) { should eq(["openstack-qcow2", "openstack-raw"]) }

    it { should eq Infrastructure.for("openstack") }
    it { should_not eq Infrastructure.for("vsphere") }

    it "has openstack specific additional cloud properties" do
      expect(subject.additional_cloud_properties).to eq({"auto_disk_config" => true})
    end
  end

  describe Infrastructure::CloudStack do
    its(:name) { should eq("cloudstack") }
    its(:hypervisor) { should eq("xen") }
    its(:default_disk_size) { should eq(5120) }
    its(:disk_formats) { should eq(["vhdx"]) }
    its(:stemcell_formats) { should eq(["cloudstack-vhdx"]) }

    it { should eq Infrastructure.for("cloudstack") }
    it { should_not eq Infrastructure.for("vsphere") }

    it "has cloudstack specific additional cloud properties" do
      expect(subject.additional_cloud_properties).to eq({"auto_disk_config" => true})
    end
  end

  describe Infrastructure::Vsphere do
    its(:name) { should eq("vsphere") }
    its(:hypervisor) { should eq("esxi") }
    its(:default_disk_size) { should eq(5120) }
    its(:disk_formats) { should eq(["ovf"]) }
    its(:stemcell_formats) { should eq(["vsphere-ova", "vsphere-ovf"]) }

    it { should eq Infrastructure.for("vsphere") }
    it { should_not eq Infrastructure.for("aws") }

    it "has vsphere specific additional cloud properties" do
      expect(subject.additional_cloud_properties).to eq({"root_device_name" => "/dev/sda1"})
    end
  end

  describe Infrastructure::Azure do
    its(:name) { should eq("azure") }
    its(:hypervisor) { should eq("hyperv") }
    its(:default_disk_size) { should eq(5120) }
    its(:disk_formats) { should eq(["vhd"]) }
    its(:stemcell_formats) { should eq(["azure-vhd"]) }

    it { should eq Infrastructure.for("azure") }

    let(:base_cloud_properties) do
      {
        "root_device_name" => "/dev/sda1",
        "generation" => "gen2",
        "accelerated_networking" => true,
        "disk_controller_types" => ["scsi", "nvme"],
        "security_type" => "TrustedLaunchSupported"
      }
    end

    it "has azure specific additional cloud properties" do
      expect(subject.additional_cloud_properties).to eq(base_cloud_properties)
    end

    describe "#additional_cloud_properties_for" do
      it "enables hibernation for amd64" do
        expect(subject.additional_cloud_properties_for("amd64"))
          .to eq(base_cloud_properties.merge("hibernation" => true))
      end

      it "omits hibernation for arm64" do
        expect(subject.additional_cloud_properties_for("arm64"))
          .to eq(base_cloud_properties)
      end
    end
  end
end
