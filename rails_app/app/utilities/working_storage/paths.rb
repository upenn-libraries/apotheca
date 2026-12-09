class WorkingStorage
  # Represents multiple filepaths in S3. Used to find a file within a set of paths.
  class Paths
    class DuplicateFile < StandardError; end

    # @param storage [WorkingStorage]
    # @param paths [Array<String>]
    def initialize(storage, paths)
      @storage = storage
      @paths = paths.map { |p| storage.path(p) }
    end

    # @return [Hash]
    def directory
      @directory ||= @paths.sum(&:filepaths).group_by { |f| File.basename(f) }
    end

    # Files that are located in multiple paths.
    #
    # @return [Array<String>]
    def duplicates
      directory.select { |_, v| v.length > 1 }.keys
    end

    # Finds file.
    #
    # @param filename [String]
    # @return [nil] if file not found
    # @return [String] path to file if it was found
    # @raise DuplicateFile if file was located in two places #TODO: look up the format for this documentation.
    def find(filename)
      found_at = directory[filename]

      raise(DuplicateFile, "Duplicate files found for #{filename}") if found_at.length > 1

      found_at.length.zero? ? nil : found_at.first
    end
  end
end