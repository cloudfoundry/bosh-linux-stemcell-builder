require "spec_helper"
require "tmpdir"
require "bosh/stemcell/archive_handler"

module Bosh::Stemcell
  describe ArchiveHandler do
    subject(:archiver) { described_class.new }

    let(:shell) { instance_double(Bosh::Core::Shell) }

    before do
      allow(Bosh::Core::Shell).to receive(:new).and_return(shell)
    end

    describe "compress" do
      it "compresses the given directory" do
        expect(shell).to receive(:run).with("sudo tar -cz -f some.tar.gz -C some_dir .")

        archiver.compress("some_dir", "some.tar.gz")
      end

      it "creates the archive's parent directory before compressing" do
        Dir.mktmpdir do |dir|
          archive = File.join(dir, "missing", "nested", "some.tar.gz")
          expect(shell).to receive(:run).with("sudo tar -cz -f #{archive} -C some_dir .") do
            expect(File.directory?(File.dirname(archive))).to be(true)
          end

          archiver.compress("some_dir", archive)
        end
      end
    end
  end
end
