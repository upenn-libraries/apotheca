# frozen_string_literal: true

class WorkingStorage
  # Class used to find and list files within a set of paths.
  class Searcher
    class DuplicateFile < StandardError; end

    # @param storage [WorkingStorage]
    # @param paths [Array<String>]
    def initialize(storage, paths)
      @storage = storage
      @paths = paths.map { |p| storage.path(p) }
    end

    # Finds filepath.
    #
    # @param filename [String]
    # @return [nil] if file not found
    # @return [String] path to file if it was found
    # @raise [DuplicateFile] if file was located in two places
    def find(filename)
      found_at = directory.fetch(filename, [])

      raise(DuplicateFile, "Duplicate files found for #{filename} at #{found_at.to_sentence}") if found_at.length > 1

      found_at.first
    end

    private

    # Map of filename to filepaths.
    #
    # @return [Hash<String, Array<String>>]
    def directory
      @directory ||= @paths.flat_map(&:filepaths).group_by { |f| ::File.basename(f) }
    end
  end
end
