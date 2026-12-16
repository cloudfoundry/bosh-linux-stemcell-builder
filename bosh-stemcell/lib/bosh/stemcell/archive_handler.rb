require "fileutils"

module Bosh::Stemcell
  class ArchiveHandler
    def initialize
      @shell = Bosh::Core::Shell.new
    end

    def compress(directory, archive_filename)
      FileUtils.mkdir_p(File.dirname(archive_filename))
      @shell.run("sudo tar -cz -f #{archive_filename} -C #{directory} .")
    end
  end
end
