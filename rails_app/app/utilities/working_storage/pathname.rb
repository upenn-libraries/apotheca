# frozen_string_literal: true

class WorkingStorage
  # Represents a file or directory in AWS S3, but not the file itself.
  #
  # @use storage = WorkingStorage.find('sceti')
  #      path = storage.path('/very-important/folder')
  #      path.valid?
  class Pathname
    attr_reader :storage

    # @param storage [WorkingStorage]
    # @param path [String]
    def initialize(storage, path)
      @storage = storage
      @path = path
    end

    # Returns true if the given path exists within the bucket. Checks for valid filepaths and directories.
    #
    # This will return true even if files aren't present at this exact directory.
    #
    # @return [Boolean]
    def valid?
      list = storage.list_objects_v2(
        max_keys: 1,
        prefix: normalized_path
      )
      list.key_count == 1
    end

    # Filepaths for files present at this path. Assumes a key is a file if it has a file extension. Does not
    # follow subdirectories and does not include dotfiles.
    #
    # @return [Array<String>]
    def filepaths
      keys.delete_if do |k|
        (k == normalized_path && k.ends_with?('/')) || subdirectory?(k) || dotfile?(k)
      end
    end

    # Filenames for all files present at this path. Assumes a key is a file if it has a file extension. Does not
    # follow subdirectories and does not include dotfiles.
    #
    # @return [Array<String>]
    def filenames
      filepaths.map { |f| ::File.basename(f) }
    end

    # Mimics a file directory structure in S3 by normalizing the path.
    #
    # @return [String]
    def normalized_path
      @normalized_path ||= create_normalized_path
    end

    private

    # Returns all the S3 keys at the given path. Does not follow subdirectories. Includes files, dotfiles,
    # subdirectories, and the original path itself.
    #
    # @return [Array<String>]
    def keys
      keys = []
      continuation_token = nil

      loop do
        list = storage.list_objects_v2(
          prefix: normalized_path, continuation_token: continuation_token
        )
        keys.concat(list.contents.map(&:key))
        continuation_token = list.next_continuation_token
        break unless list.is_truncated
      end

      keys
    end

    # Returns true if key is a dotfile.
    #
    # @param key [String] S3 key under path
    # @return [Boolean]
    def dotfile?(key)
      key.delete_prefix(normalized_path).starts_with?('.')
    end

    # Returns true if key is a subdirectory.
    #
    # @param key [String] S3 key under path
    # @return [Boolean]
    def subdirectory?(key)
      key.delete_prefix(normalized_path).include?('/')
    end

    # Generates normalized path for S3. This method assumes that all files have extensions.
    # Removes / at the beginning. Adds / to the end if it's a directory.
    #
    # @return [String]
    def create_normalized_path
      path = @path.delete_prefix('/')
      return path if %r{\.[^/]+$}.match?(path)

      path += '/' if path.present? && !path.end_with?('/')
      path
    end
  end
end
