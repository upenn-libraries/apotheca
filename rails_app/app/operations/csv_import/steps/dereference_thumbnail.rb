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
        return Success(data) if skip_dereference?(data, item)

        thumbnail = data.delete(:thumbnail)
        asset = item.presenter.find_asset(thumbnail)

        if asset
          data[:thumbnail_asset_id] = asset.id.to_s
          Success(data)
        else
          Failure(error: :thumbnail_not_found)
        end
      end

      # @param data [Hash]
      # @param item [ItemResource, nil]
      # @return [Boolean]
      def skip_dereference?(data, item)
        item.blank? || data[:thumbnail].blank? || data.dig(:assets, :arranged).present?
      end
    end
  end
end
