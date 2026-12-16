# frozen_string_literal: true

module CSVImport
  module Steps
    # Asset annotations and transcriptions require further normalization.
    class NormalizeAssetAttributes
      include Dry::Monads[:result]

      def call(data)
        [:arranged, :unarranged].each do |key|
          Array.wrap(data.dig(:assets, key)).each do |asset|
            if asset.key?(:annotation)
              asset[:annotations] = asset.delete(:annotation)&.map { |t| { text: t } }
            end

            if asset.key?(:transcription)
              asset[:transcriptions] = asset.delete(:transcription)&.map { |t| { mime_type: 'text/plain', contents: t } }
            end
          end
        end

        Success(data)
      end
    end
  end
end
