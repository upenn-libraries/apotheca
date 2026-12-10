# frozen_string_literal: true

module CSVImport
  module Steps
    # Extracting OCR attributes and adding it to the data hash.
    class AddOCRAttributes
      include Dry::Monads[:result]

      # TODO: documentation
      def call(data, alma_metadata, item)
        ocr_attributes = OCRAttributes.new(data, alma_metadata, item)

        return Success(data) unless ocr_attributes.printed?

        data[:ocr] = ocr_attributes.to_h

        Success(data)
      end

      # Logic to extract OCR attributes from alma_metadata, item and csv import data.
      class OCRAttributes
        def initialize(data, alma_metadata, item)
          @data = data
          @alma_metadata = alma_metadata
          @item = item
        end

        def printed?
          # TODO
        end

        def ocr_strategy
          data[:ocr_strategy] || item&.ocr_strategy
        end

        def viewing_direction
          # TODO
        end

        #### OCR Languages
        def languages(data, alma_metadata, item)
          language_codes = extract_language_codes(data[:descriptive_metadata][:language])

          return language_codes if language_codes.present?

          language_codes = extract_language_codes(alma_metadata.fetch(:language, [])) if bibnumber.present?

          return language_codes if language_codes.present? || item.blank?

          extract_language_codes(item.descriptive_metadata.language)
        end

        # @param data [Array]
        # @return [Array<String>]
        def extract_language_codes(data)
          Array.wrap(data).pluck(:value).flat_map { |l| ISO_639.find_by_english_name(l)&.first(2) }.compact_blank
        end

        def to_h
          {
            ocr_strategy: ocr_strategy,
            languages: languages,
            viewing_direction: viewing_direction,
          } 
        end
      end
    end
  end
end