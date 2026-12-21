# frozen_string_literal: true

module CSVImport
  module Steps
    # Convert thumbnail to thumbnail_asset_id when updating an Item.
    class DereferenceThumbnail
      include Dry::Monads[:result]

      # If updating an item and no assets are provided, need to dereference the thumbnail to its identifier.
      #
      # @param data [Hash]
      # @param item [ItemResource, nil]
      def call(data, item)
        return Success(data) unless item

        arranged = data.dig(:assets, :arranged)

        return Success(data) if data[:thumbnail].blank? || arranged.present?

        thumbnail = data.delete(:thumbnail)
        asset = item.presenter.assets.find { |a| thumbnail == a.original_filename }

        if asset
          data[:thumbnail_asset_id] = asset.id.to_s
          Success(data)
        else
          Failure(error: :thumbnail_not_found)
        end
      end
    end
  end
end
