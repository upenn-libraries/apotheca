# frozen_string_literal: true

module CSVImport
  module Steps
    # Validates asset paths and thumbnails
    class ValidateAssets
      include Dry::Monads[:result]
      # @param data [Hash]
      # @param item [ItemResource]
      def call(data, item)
        missing_files = missing_files(data)
        return Failure(error: :file_not_found, filenames: missing_files) if missing_files.present?
        return Failure(error: :thumbnail_not_found) if thumbnail_not_found?(data, item)

        Success(data)
      end

      private

      # @param data [Hash]
      # @param item [ItemResource]
      def thumbnail_not_found?(data, item)
        thumbnail = data[:thumbnail]
        return false if thumbnail.blank?
        return false if item && item.presenter.assets.any? { |a| thumbnail == a[:original_filename] }

        data[:assets][:arranged].none? { |a| thumbnail == a[:filename] }
      end

      # @param data [Hash]
      # @return [Array<String>]
      def missing_files(data)
        data.fetch(:assets, {}).slice(:arranged, :unarranged).flat_map do |_k, assets|
          assets.filter_map { |asset| asset[:filename] if asset[:id].blank? && asset[:path].blank? }
        end
      end
    end
  end
end
