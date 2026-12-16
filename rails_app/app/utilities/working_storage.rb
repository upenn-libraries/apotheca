# frozen_string_literal: true

# Class to represent S3 buckets that are used as "working storage" to hold files until
# they are ready to be loaded. Storage endpoints are configured in the Settings.
class WorkingStorage
  REQUIRED_CONFIG_KEYS = %i[access_key_id secret_access_key region].freeze

  attr_reader :name, :config

  delegate :client, to: :shrine

  # Find WorkingStorage.
  #
  # @param name [String, Symbol] storage name
  # @return [WorkingStorage, nil]
  def self.find(name)
    all.find { |s| s.name.to_s == name }
  end

  # Returns all correctly configured WorkingStorage endpoints.
  #
  # @return [Array<WorkingStorage>]
  def self.all
    Settings.working_storage.filter_map do |name, config|
      next unless REQUIRED_CONFIG_KEYS.all? { |k| config[k].present? }

      new(name: name, **config)
    end
  end

  # Initialize working storage from configuration.
  #
  # @param name [Symbol, String] name of storage
  # @param config [Hash] S3 storage configuration options
  def initialize(name:, **config)
    @name = name.to_s
    @config = config.deep_symbolize_keys
  end

  def shrine
    @shrine ||= Shrine::Storage::S3.new(**config)
  end

  # Bucket name.
  #
  # @return [String] bucket name
  def bucket
    @bucket ||= config[:bucket]
  end

  # Wrapper around AWS ListObjectsV2 API.
  #
  # @see Aws::S3::Client#list_objects_v2
  def list_objects_v2(**params)
    client.list_objects_v2(bucket: bucket, **params)
  end

  # Returns file at the given location.
  #
  # Using Shrine's open method is more efficient for downloading a file in AWS.
  #
  # @return [WorkingStorage::File]
  def file(key)
    tempfile = Tempfile.new(binmode: true)
    io = shrine.open(key, rewindable: false)
    io.each_chunk { |chunk| tempfile.write(chunk) }
    io.close
    tempfile.rewind

    File.new(tempfile: tempfile, key: key)
  end

  # Returns the sha256 checksum for a file at the given location. AWS S3 does not automatically calculate
  # checksums, so we will be calculating them manually as needed.
  #
  # @param key [String]
  # @return [Digest::SHA256] sha256 checksum
  def checksum_sha256(key)
    io = shrine.open(key, rewindable: false) # Using Shrine's open method to fetch file in chunks.

    checksum = Digest::SHA256.new
    io.each_chunk { |chunk| checksum.update(chunk) }
    io.close

    checksum
  end

  # Returns object representing a path.
  #
  # @param [String]
  # @return [WorkingStorage::Pathname]
  def path(path)
    Pathname.new(self, path)
  end

  # Returns searcher object used to search for files in a set a paths.
  #
  # @use storage = WorkingStorage.find('sceti')
  #      searcher = storage.searcher(paths)
  #      searcher.find('invalid.tiff')
  #
  # @param paths [Array<String>]
  # @return [WorkingStorage::Searcher]
  def searcher(paths)
    Searcher.new(self, paths)
  end

  # Represents file retrieved from S3.
  #
  # Combines a Tempfile object and other information about the file retrieved. This class
  # delegates most of its behavior to the Tempfile object and adds in some additional methods. Was
  # inspired by ActionDispatch::Http::UploadedFile.
  class File
    attr_reader :tempfile, :key

    delegate_missing_to :tempfile

    def initialize(tempfile:, key:)
      @tempfile = tempfile
      @key = key
    end

    def original_filename
      key.split('/').last
    end
  end
end
