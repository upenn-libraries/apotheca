# frozen_string_literal: true

module CSVImport
  # Operation to prepare the data for processing by performing expensive file lookups, merging asset data,
  # normalizing data and performing final validations.
  class PreProcess < Operation
    operate_on :call, :pre_process_item_data, :pre_process_asset_data
    # @param data [Hash]
    def call(data)
      item = step fetch_item(data) if identifier?(data)

      data = step pre_process_item_data(data, item)

      step pre_process_asset_data(data, item)
    end

    # @param data [Hash]
    # @param item [ItemResource, nil]
    def pre_process_item_data(data, item)
      data = step add_item_attributes(data, item)

      alma_metadata = step fetch_alma_metadata(data)

      step add_ocr_attributes(data, alma_metadata, item)
    end

    # @param data [Hash]
    # @param item [ItemResource, nil]
    def pre_process_asset_data(data, item)
      data = step add_filepaths(data)

      data = step normalize_asset_attributes(data)

      data = step merge_existing_assets(data, item)

      data = step dereference_thumbnail(data, item)

      step validate_assets(data, item)
    end

    # @param data [Hash]
    def fetch_item(data)
      Item::Find.call(data[:unique_identifier] || data[:id])
    end

    # @param data [Hash]
    # @param item [ItemResource, nil]
    def add_item_attributes(data, item)
      return Success(data) unless item

      data[:optimistic_lock_token] = item.optimistic_lock_token
      data[:id] = item.id.to_s if data[:id].blank?
      data.delete(:unique_identifier)

      Success(data)
    end

    # Fetch metadata from Alma if bibnumber present. Returns error if bibnumber was not found in Alma.
    #
    # @param data [Hash]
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
    # @param item [ItemResource, nil]
    def merge_existing_assets(data, item)
      Steps::MergeExistingAssets.new.call(data, item)
    end

    # @param data [Hash]
    # @param item [ItemResource, nil]
    def dereference_thumbnail(...)
      Steps::DereferenceThumbnail.new.call(...)
    end

    # @param data [Hash]
    # @param item [ItemResource, nil]
    def validate_assets(data, item)
      Steps::ValidateAssets.new.call(data, item)
    end

    private

    # @param data [Hash]
    # @return [Boolean]
    def identifier?(data)
      data[:unique_identifier] || data[:id]
    end
  end
end
