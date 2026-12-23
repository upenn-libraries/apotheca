# frozen_string_literal: true

module CSVImport
  module Steps
    # Asset annotations and transcriptions require further normalization.
    class NormalizeAssetAttributes
      include Dry::Monads[:result]

      def call(data)
        %i[arranged unarranged].each do |key|
          Array.wrap(data.dig(:assets, key)).each do |asset|
            asset[:annotations] = normalized_annotations(asset.delete(:annotation)) if asset.key?(:annotation)

            if asset.key?(:transcription)
              asset[:transcriptions] = normalized_transcriptions(asset.delete(:transcription))
            end
          end
        end

        Success(data)
      end

      private

      def normalized_annotations(annotations)
        annotations&.map { |t| { text: t } }
      end

      def normalized_transcriptions(transcriptions)
        transcriptions&.map { |t| { mime_type: 'text/plain', contents: t } }
      end
    end
  end
end
