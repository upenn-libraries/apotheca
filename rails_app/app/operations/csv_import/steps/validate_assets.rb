# frozen_string_literal: true

module CSVImport
  module Steps
    # Validates asset paths and thumbnails
    class ValidateAssets
      # @param data [Hash]
      # @param item [ItemResource]
      def call(data, item)
        return Failure(error: :file_not_found) if file_not_found?(data)
        return Failure(error: :thumbnail_not_found) if thumbnail_not_found?(data, item)

        Success(data)
      end

      private

      # @param data [Hash]
      # @param item [ItemResource]
      def thumbnail_not_found?(data, item)
        thumbnail = data[:thumbnail]
        return false if thumbnail.blank?
        return false if item.presenter.assets.any { |a| thumbnail == a[:original_filename] }

        data[:assets][:arranged].none? { |a| thumbnail == a[:filename] }
      end

      # @param data [Hash]
      def file_not_found?(data)
        %i[arranged unarranged].each { |key| data[:assets][key].any? { |a| a.id.blank? && a[:path].blank? } }
      end
    end
  end
end
