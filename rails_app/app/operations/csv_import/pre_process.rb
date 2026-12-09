# frozen_string_literal: true

module CSVImport
  class PreProcess < Operation

    def call(data)
      item = step fetch_item(data)
      alma_metadata = step fetch_alma_metadata(data)

      # add_ocr_attributes(data, alma_metadata, item)
      data = step add_ocr_attributes(data, alma_metadata, item) # add ocr_metadata, ocr: { ocr_strategy, viewing_direction, language }
      # todo: figure out if we have to regenerate all assets here?

      data = step locate_files(data) # locate files in storage

      data = step merge_current_assets(data, item)

      data = step validate_assets(data) # check that all files needed are present in storage

      # todo: if create, every file must be present
      # todo: if update and assets are provided, every present asset must be provided
      # todo: if update, validate thumbnail present in assets or within item (find thumbnail?)

      data
    end

    def fetch_item(data)
      #todo
    end

    ### Fetching files from storage.
    # Fetch metadata from Alma if bibnumber present. Returns error if bibnumber was not found in Alma.
    def fetch_alma_metadata(data)
      bibnumber = data.dig(:metadata, :bibnumber, 0, :value)

      return Success({}) if bibnumber.blank?

      begin
        alma_metadata = MetadataExtractor::Alma.new.descriptive_metadata(bibnumber)
        Success(alma_metadata)
      rescue MetadataExtractor::Alma::Client::Error
        Failure(error: :bibnumber_invalid, bibnumber: bibnumber)
      end
    end

    def add_ocr_attributes(data, alma_metadata, item)
      ocr_attributes = OCRAttributes.new(data, alma_metadata, item)

      return Success(data) unless ocr_attributes.printed?

      data[:ocr] = {
        ocr_strategy: ocr_attributes.ocr_strategy,
        languages: ocr_attributes.languages,
        viewing_direction: ocr_attributes.viewing_direction,
      }

      Success(data)
    end

    def find_files(data)
      FindFiles.new(storage, paths).add_filepaths(data)
    end

    # Find each file in storage if storage data is provided. Adds filepath information to data hash if file is found in storage.
    def locate_files(data)
      storage = WorkingStorage.find(data.dig(:assets, :storage))
      paths = Array.wrap(data.dig(:assets,:path))

      return Success(data) if storage.nil? || paths.blank?

      searcher = storage.paths(paths)

      [:arranged, :unarranged].each do |key|
        data[:assets][key].each do |asset|
          next unless asset[:filename]

          asset[:path] = searcher.find(asset[:filename])
        end
      end

      Success(data)
    rescue WorkingStorage::Paths::DuplicateFile => e
      Failure(error: :duplicate_files_found, exception: e) # todo: error message from exception contains filepath information
    rescue StandardError => e
      Failure(error: :unexpected_error_locating_file)
    end

    ### Merge current assets
    def merge_current_assets(data, item)
      # MergeAssets.new(item).merge_assets(data)
      return Success(data) if item.blank? # no assets present

      storage = WorkingStorage.find(data[:assets][:storage])

      current_assets = item.assets

      [:arranged, :unarranged].each do |key|
        data[:assets][key].each do |a|
          asset = current_assets.find { |f| f[:original_filename] == a[:filename] }
          next unless asset

          a[:id] = id

          # go through all attributes and remove any attributes values that have not changed
          a.delete(:file) if a.key?(:file) && (asset.technical_metadata.sha256 == storage.checksum_sha256(a[:file]))
          # TODO: need to do label, annotation, transcription and label

        end
      end
    end

    def validate_assets(data)
      # if asset does not have an id, then it has to have a file defined
      # if assets are defined thumbnail must be present in assets
    end
  end
end