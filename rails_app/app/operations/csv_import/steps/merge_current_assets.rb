# frozen_string_literal: true

module CSVImport
  module Steps
    # TODO
    class MergeCurrentAssets

      ### Merge current assets
      def call(data, item)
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

      # Returns data that has changed between the existing_asset and the new_asset
      #
      # @param existing_asset [AssetResource]
      # @param new_asset [Hash]
      def merge(existing_asset, new_asset, storage)


      end

      def diff(field, existing_asset, new_asset)
      end

    end
  end
end
