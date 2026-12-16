# frozen_string_literal: true

module CSVImport
  class PreProcess < Operation

    def call(data)
      item = step fetch_item(data) if identifier?(data)

      data = step preserve_optimistic_lock_token(data, item)

      data = step add_ocr_attributes(data, alma_metadata, item)

      data = step add_filepaths(data)

      data = step normalize_asset_attributes(data)

      data = step merge_existing_assets(data, item)

      data = step validate_assets(data, item) # check that all files needed are present in storage

      # todo: if create, every file must be present
      # todo: if update and assets are provided, every present asset must be provided
      # todo: if update, validate thumbnail present in assets or within item (find thumbnail?)

      data
    end

    def fetch_item(data)
      Item::Find.call(data[:unique_identifier] || data[:uuid])
    end

    # @param data [Hash]
    # @param item [ItemResource, Nil]
    def preserve_optimistic_lock_token(data, item)
      return Success(data) unless item

      data[:optimistic_lock_token] = item.optimistic_lock_token

      Success(data)
    end

    # @param data [Hash]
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

    def preserve_optimistic_lock_token(data, item)
      Steps::PreserveOptimisticLockToken.call(data, item)
    end

    def add_ocr_attributes(...)
      Steps::AddOCRAttributes.call(...)
    end

    def add_filepaths(data)
      Steps::AddFilepaths.call(data)
    end

    def normalize_asset_attributes(data)
      Steps::NormalizeAssetAttributes.call(data)
    end

    def merge_existing_assets(data, item)
      Steps::MergeExistingAssets.call(data, item)
    end

    def validate_assets(data, item)
      Steps::ValidateAssets.call(data, item)
    end
  end
end