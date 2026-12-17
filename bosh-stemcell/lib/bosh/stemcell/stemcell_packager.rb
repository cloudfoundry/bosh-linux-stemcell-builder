require "psych"
require "open3"

module Bosh
  module Stemcell
    class StemcellPackager
      def initialize(options = {})
        @definition = options.fetch(:definition)
        @version = options.fetch(:version)
        @stemcell_build_path = File.join(options.fetch(:work_path), "stemcell")
        @tarball_path = options.fetch(:tarball_path)
        @disk_size = options.fetch(:disk_size)
        @runner = options.fetch(:runner)
        @collection = options.fetch(:collection)
      end

      def package(disk_format)
        File.delete(stemcell_image_path) if File.exist?(stemcell_image_path)

        runner.configure_and_apply(collection.package_stemcell_stages(disk_format))

        write_manifest(disk_format)
        create_tarball(disk_format)
      end

      private

      attr_reader :definition, :version, :stemcell_build_path, :tarball_path, :disk_size, :runner, :collection

      def write_manifest(disk_format)
        manifest_filename = File.join(stemcell_build_path, "stemcell.MF")
        File.write(manifest_filename, Psych.dump(manifest(disk_format)))
      end

      def manifest(disk_format)
        infrastructure = definition.infrastructure

        stemcell_name = "bosh-#{definition.stemcell_name(disk_format)}"
        manifest = {
          "name" => stemcell_name,
          "version" => version.to_s,
          "bosh_protocol" => 1,
          "api_version" => 3,
          "sha1" => image_checksum,
          "operating_system" => "#{definition.operating_system.name}-#{definition.operating_system.version}",
          "stemcell_formats" => infrastructure.stemcell_formats,
          "agent_features" => agent_features,
          "cloud_properties" => manifest_cloud_properties(disk_format, infrastructure, stemcell_name)
        }

        manifest["cloud_properties"]["features"] << "secure_boot" if secure_boot_supported?
        manifest
      end

      # The agent only enables systemd-supervised jobs on Resolute.
      def agent_features
        (definition.operating_system.version == "resolute") ? ["systemd-jobs"] : []
      end

      def secure_boot_supported?
        definition.operating_system.version == "resolute" &&
          %w[azure vsphere].include?(definition.infrastructure.name)
      end

      def manifest_cloud_properties(disk_format, infrastructure, stemcell_name)
        architecture = infrastructure.architecture_name(definition.architecture)

        {
          "name" => stemcell_name,
          "version" => version.to_s,
          "infrastructure" => infrastructure.name,
          "features" => [],
          "hypervisor" => infrastructure.hypervisor,
          "disk" => disk_size,
          "disk_format" => disk_format,
          "container_format" => "bare",
          "os_type" => "linux",
          "os_distro" => definition.operating_system.name,
          "architecture" => architecture
        }.merge(infrastructure.additional_cloud_properties)
      end

      def create_tarball(disk_format)
        stemcell_name = ArchiveFilename.new(version, definition, "bosh-stemcell", disk_format).to_s
        tarball_name = File.join(tarball_path, stemcell_name)

        expected = ["stemcell.MF", "packages.txt", "dev_tools_file_list.txt", "image", "sbom.spdx.json", "sbom.cdx.json"]
        Dir.chdir(stemcell_build_path) do
          stdout, stderr, status = Open3.capture3("ls")
          raise stderr unless status.success?

          actual = stdout.split(" ")
          missing = expected.reject { |f| actual.include?(f) }
          raise "Files are missing from stemcell directory: #{missing.join(" ")}" unless missing.empty?

          extra = actual.reject { |f| expected.include?(f) }
          raise "Extra files found in stemcell directory: #{extra.join(" ")}" unless extra.empty?

          _, stderr, status = Open3.capture3("tar zcf #{tarball_name} #{expected.join(" ")}")
          raise stderr unless status.success?
        end

        tarball_name
      end

      def image_checksum
        `shasum -a 1 #{stemcell_image_path}`.split(/\s/).first
      end

      def stemcell_image_path
        File.join(stemcell_build_path, "image")
      end
    end
  end
end
