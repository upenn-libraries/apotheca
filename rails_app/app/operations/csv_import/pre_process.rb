# frozen_string_literal: true

module CSVImport
  class PreProcess < Operation

    # TODO: need to preserve optimistic_lock_token when doing item or asset updates
    def call(data)
      item = step fetch_item(data)
      alma_metadata = step fetch_alma_metadata(data)

      data = step add_ocr_attributes(data, alma_metadata, item)
      # todo: figure out if we have to regenerate all assets here?

      data = step add_filepaths(data) 

      data = step merge_current_assets(data, item)

      data = step validate_assets(data) # check that all files needed are present in storage

      # todo: if create, every file must be present
      # todo: if update and assets are provided, every present asset must be provided
      # todo: if update, validate thumbnail present in assets or within item (find thumbnail?)

      data
    end

    def fetch_item(data)
      Item::Find.call(data[:unique_identifier] || data[:uuid])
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

    def add_ocr_attributes(...)
      Steps::AddOCRAttributes.call(...)
    end

    def add_filepaths(data)
      Steps::AddFilepaths.call(data)
    end

    ### Merge current assets
    def merge_current_assets(data, item)
      # MergeAssets.new(item).merge_assets(data)
      return Success(data) if item.blank? # no assets present

      storage = WorkingStorage.find(data[:assets][:storage])

      current_assets = item.assets

      [:arranged, :unarranged].each do |key|
        data[:assets][key].map do |a|

          
          asset = current_assets.find { |f| f[:original_filename] == a[:filename] }
          next unless asset

          MergeAsset.new(asset_data, asset).merge # add seperate class, return { id: ''}


          a[:id] = id

          # go through all attributes and remove any attributes values that have not changed
          a.delete(:path) if a.key?(:path) && (asset.technical_metadata.sha256 == storage.checksum_sha256(a[:file]))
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