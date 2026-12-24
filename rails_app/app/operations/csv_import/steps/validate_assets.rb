# frozen_string_literal: true

module CSVImport
  module Steps
    # Validates asset paths and thumbnails
    class ValidateAssets
      include Dry::Monads[:result]
      # @param data [Hash]
      # @param item [ItemResource]
      def call(data, item)
        if (missing_files = missing_files(data)).present?
          return Failure(error: :file_not_found, filenames: missing_files.to_sentence)
        end

        if (missing_assets = missing_assets(data, item)).present?
          return Failure(error: :assets_not_found, missing_assets: missing_assets.to_sentence)
        end

        return Failure(error: :thumbnail_not_found) if thumbnail?(data) && thumbnail_missing?(data)

        Success(data)
      end

      private

      # @param data [Hash]
      def thumbnail?(data)
        data[:thumbnail].present?
      end

      # @param data [Hash]
      def thumbnail_missing?(data)
        Array.wrap(data.dig(:assets, :arranged)).none? { |a| data[:thumbnail] == a[:filename] }
      end

      # @param data [Hash]
      # @return [Array<String>]
      def missing_files(data)
        data.fetch(:assets, {}).slice(:arranged, :unarranged).flat_map do |_k, assets|
          assets.filter_map { |asset| asset[:filename] if asset[:id].blank? && asset[:path].blank? }
        end
      end

      # Returning any existing assets that are missing from the data hash.
      #
      # @param data [Hash]
      # @param item [ItemResource, nil]
      # @return [Array<String>]
      def missing_assets(data, item)
        return false if item.blank? || data.dig(:assets, :arranged).blank?

        filenames = Array.wrap(data.dig(:assets, :arranged)).pluck(:filename) +
                    Array.wrap(data.dig(:assets, :unarranged)).pluck(:filename)

        item.presenter.assets.map(&:original_filename) - filenames
      end
    end
  end
end
