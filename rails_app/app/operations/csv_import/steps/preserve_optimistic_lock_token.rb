# frozen_string_literal: true

module CSVImport
  module Steps
    # Adds optimistic lock token to data
    class PreserveOptimisticLockToken
      include Dry::Monads[:result]

      #  @param data [Hash]
      #  @param item [ItemResource]
      def call(data, item)
        return Success(data) unless item

        data[:optimistic_lock_token] = item.optimistic_lock_token

        return Success(data) unless new_or_existing_assets?(data, item)

        data = add_lock_token_to_assets(data, item)

        Success(data)
      end

      private

      #  @param data [Hash]
      #  @param item [ItemResource]
      #  @return [Hash]
      def add_lock_token_to_assets(data, item)
        data.fetch(:assets, {}).slice(:arranged, :unarranged).each do |_k, asset_data|
          asset_data.each do |asset|
            existing_asset = item.presenter.assets.find { |item_asset| item_asset[:original_filename] == asset[:filename] }
            asset[:optimistic_lock_token] = existing_asset.optimistic_lock_token if existing_asset
          end
        end
        data
      end

      #  @param data [Hash]
      #  @param item [ItemResource]
      # @return [Boolean]
      def new_or_existing_assets?(data, item)
        data[:assets].present? && item.presenter.assets.present?
      end
    end
  end
end
