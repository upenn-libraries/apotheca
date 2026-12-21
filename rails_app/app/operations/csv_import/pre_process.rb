# frozen_string_literal: true

module CSVImport
  class PreProcess < Operation

    # @param data [Hash]
    def call(data)
      item = step fetch_item(data) if identifier?(data)

      data = step add_item_attributes(data, item) if item

      alma_metadata = step fetch_alma_metadata(data)

      data = step add_ocr_attributes(data, alma_metadata, item)

      data = step add_filepaths(data)

      data = step normalize_asset_attributes(data)

      data = step merge_existing_assets(data, item)

      data = step dereference_thumbnail(data, item)

      step validate_assets(data, item) # check that all files needed are present in storage

      # todo: if create, every file must be present
      # todo: if update and assets are provided, every present asset must be provided
      # todo: if update, validate thumbnail present in assets or within item (find thumbnail?)
    end

    # @param data [Hash]
    def fetch_item(data)
      Item::Find.call(data[:unique_identifier] || data[:uuid])
    end

    # @param data [Hash]
    # @param item [ItemResource]
    def add_item_attributes(data, item)
      data[:optimistic_lock_token] = item.optimistic_lock_token
      data[:uuid] = item.id.to_s if data[:uuid].blank?
      data.delete(:unique_identifier)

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

    def add_ocr_attributes(...)
      Steps::AddOCRAttributes.new.call(...)
    end

    # @param data [Hash]
    def add_filepaths(data)
      Steps::AddFilepaths.new.call(data)
    end

    # @param data [Hash]
    def normalize_asset_attributes(data)
      Steps::NormalizeAssetAttributes.new.call(data)
    end

    # @param data [Hash]
    # @param item [ItemResource, Nil]
    def merge_existing_assets(data, item)
      Steps::MergeExistingAssets.new.call(data, item)
    end

    # @param data [Hash]
    # @param item [ItemResource, Nil]
    def dereference_thumbnail(...)
      Steps::DereferenceThumbnail.new.call(...)
    end

    # @param data [Hash]
    # @param item [ItemResource, Nil]
    def validate_assets(data, item)
      Steps::ValidateAssets.new.call(data, item)
    end

    private

    # @param data [Hash]
    # @return [Boolean]
    def identifier?(data)
      data[:unique_identifier] || data[:uuid]
    end
  end
end