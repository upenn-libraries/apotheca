# frozen_string_literal: true

module CSVImport
  module Steps
    # Merging existing assets with the asset data provided.
    class MergeExistingAssets
      include Dry::Monads[:result]

      # For each asset, adds id of found asset and removes any unchanged attributes.
      #
      # @param data [Hash]
      # @param item [ItemResource, nil]
      def call(data, item)
        return Success(data) unless item

        storage = WorkingStorage.find(data.dig(:assets, :storage))

        data = merge_each_asset(data, item, storage)

        Success(data)
      end

      # @param data [Hash]
      # @param item [ItemResource]
      # @param storage [WorkingStorage]
      def merge_each_asset(data, item, storage)
        %i[arranged unarranged].each do |key|
          next unless data.dig(:assets, key)

          data[:assets][key] = data[:assets][key].map do |update_data|
            if (existing_asset = item.presenter.find_asset(update_data[:filename]))
              # New hash with id of found asset and any changed data.
              merge(update_data, existing_asset, storage)
            else
              update_data
            end
          end
        end
        data
      end

      # Merges the update data with the existing asset. Returns hash with asset id, filename and
      # changed attributes.
      #
      # @param update_data [Hash]
      # @param existing_asset [AssetResource]
      # @param storage [WorkingStorage]
      # @return [Hash]
      def merge(update_data, existing_asset, storage)
        diff = { id: existing_asset.id.to_s,
                 filename: update_data[:filename],
                 optimistic_lock_token: existing_asset.optimistic_lock_token }

        diff.merge!(changed_attributes(update_data, existing_asset, storage))
      end

      # @param update_data [Hash]
      # @param existing_asset [AssetResource]
      # @param storage [WorkingStorage]
      # @return [Hash] hash with asset attributes that have changed with the update data
      def changed_attributes(update_data, existing_asset, storage)
        attributes = {}

        attributes[:path] = update_data[:path] if file_changed?(update_data, existing_asset, storage)
        attributes[:label] = update_data[:label] if label_changed?(update_data, existing_asset)
        attributes[:annotations] = update_data[:annotations] if annotations_changed?(update_data, existing_asset)
        attributes[:transcriptions] = update_data[:transcriptions] if transcriptions_changed?(update_data,
                                                                                              existing_asset)

        attributes
      end

      # @param update_data [Hash]
      # @param existing_asset [AssetResource]
      # @return [Boolean]
      def label_changed?(update_data, existing_asset)
        update_data.key?(:label) && (existing_asset.label != update_data[:label])
      end

      # @param update_data [Hash]
      # @param existing_asset [AssetResource]
      # @return [Boolean]
      def annotations_changed?(update_data, existing_asset)
        update_data.key?(:annotations) && existing_asset.annotations.map(&:to_json_export) != update_data[:annotations]
      end

      # @param update_data [Hash]
      # @param existing_asset [AssetResource]
      # @return [Boolean]
      def transcriptions_changed?(update_data, existing_asset)
        update_data.key?(:transcriptions) &&
          existing_asset.transcriptions.map(&:to_json_export) != update_data[:transcriptions]
      end

      # @param update_data [Hash]
      # @param existing_asset [AssetResource]
      # @param storage [WorkingStorage]
      # @return [Boolean]
      def file_changed?(update_data, existing_asset, storage)
        update_data.key?(:path) &&
          existing_asset.technical_metadata.sha256 == storage.checksum_sha256(update_data[:path])
      end
    end
  end
end
