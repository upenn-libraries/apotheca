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

        %i[arranged unarranged].each do |key|
          next unless data.dig(:assets, key)

          data[:assets][key] = data[:assets][key].map do |update_data|
            if (existing_asset = item.presenter.assets&.find { |f| f[:original_filename] == update_data[:filename] })
              # New hash with id of found asset and any changed data.
              merge(update_data, existing_asset, storage)
            else
              update_data
            end
          end
        end

        Success(data)
      end

      # Merges the update data with the existing asset. Returns hash with asset id, filename and
      # changed attributes.
      #
      # @param existing_asset [AssetResource]
      # @param update_data [Hash]
      # @return [Hash]
      def merge(update_data, existing_asset, storage)
        diff = { id: existing_asset.id.to_s, filename: update_data[:filename] }

        diff[:path] = update_data[:path] if file_changed?(update_data, existing_asset, storage)
        diff[:label] = update_data[:label] if label_changed?(update_data, existing_asset)
        diff[:annotations] = update_data[:annotations] if annotations_changed?(update_data, existing_asset)
        diff[:transcriptions] = update_data[:transcriptions] if transcriptions_changed?(update_data, existing_asset)
        diff[:optimistic_lock_token] = existing_asset.optimistic_lock_token

        diff
      end

      def label_changed?(update_data, existing_asset)
        update_data.key?(:label) && (existing_asset.label != update_data[:label])
      end

      def annotations_changed?(update_data, existing_asset)
        update_data.key?(:annotations) && existing_asset.annotations.map(&:to_json_export) != update_data[:annotations]
      end

      def transcriptions_changed?(update_data, existing_asset)
        update_data.key?(:transcriptions) &&
          existing_asset.transcriptions.map(&:to_json_export) != update_data[:transcriptions]
      end

      def file_changed?(update_data, existing_asset, storage)
        update_data.key?(:path) &&
          existing_asset.technical_metadata.sha256 == storage.checksum_sha256(update_data[:path])
      end
    end
  end
end
