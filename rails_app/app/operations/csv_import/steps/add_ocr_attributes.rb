# frozen_string_literal: true

module CSVImport
  module Steps
    # Extracting OCR attributes and adding it to the data hash.
    class AddOCRAttributes
      include Dry::Monads[:result]

      # @param data [Hash]
      # @param alma_metadata [Hash]
      # @param item [ItemResource, Nil]
      # Logic to extract OCR attributes from alma_metadata, item and csv import data.
      def call(data, alma_metadata, item)
        ocr_attributes = OCRAttributes.new(data, alma_metadata, item)

        data[:regenerate_asset_derivatives] = true if ocr_attributes.regenerate_asset_derivatives?

        data[:ocr] = ocr_attributes.to_h if ocr_attributes.printed?

        Success(data)
      rescue StandardError => e
        Failure(error: :error_when_adding_ocr_attributes, exception: e)
      end

      # Responsible for retrieving ocr data
      class OCRAttributes
        attr_reader :data, :alma_metadata, :item

        # @param data [Hash]
        # @param alma_metadata [Hash]
        # @param item [ItemResource, Nil]
        # Logic to extract OCR attributes from alma_metadata, item and csv import data.
        def initialize(data, alma_metadata, item)
          @data = data
          @alma_metadata = alma_metadata
          @item = item
        end

        # @return [Boolean]
        def printed?
          ocr_strategy == DerivativeService::Asset::Generator::Image::OCR::PRINT_MATERIAL
        end

        # @return [String, Nil]
        def ocr_strategy
          data[:ocr_strategy] || item&.ocr_strategy
        end

        # @return [String, Nil]
        def viewing_direction
          data.dig(:structural, :viewing_direction) || item&.structural_metadata&.viewing_direction
        end

        # @return [Array<String>]
        def languages
          @languages ||= resolve_languages
        end

        # @return [Boolean]
        def regenerate_asset_derivatives?
          return false if item.blank? || ocr_strategy.nil?

          ocr_strategy_changed? || viewing_direction_changed? || language_changed?
        end

        # @return [Hash]
        def to_h
          {
            ocr_strategy: ocr_strategy,
            ocr_language: languages,
            viewing_direction: viewing_direction
          }
        end

        private

        # @return [Array<String>]
        def resolve_languages
          language_codes = extract_language_codes(data.dig(:metadata, :language))

          return language_codes if language_codes.present?

          language_codes = extract_language_codes(alma_metadata.fetch(:language, []))

          return language_codes if language_codes.present? || item.blank?

          extract_language_codes(item.descriptive_metadata.language)
        end

        # @param data [Array]
        # @return [Array<String>]
        def extract_language_codes(data)
          Array.wrap(data).pluck(:value).flat_map { |l| ISO_639.find_by_english_name(l)&.first(2) }.compact_blank # rubocop:disable Rails/DynamicFindBy -- ISO_639 API
        end

        # @return [Boolean]
        def language_changed?
          languages.uniq.sort != item.language_codes.uniq.sort
        end

        # @return [Boolean]
        def viewing_direction_changed?
          viewing_direction != item.structural_metadata.viewing_direction
        end

        # @return [Boolean]
        def ocr_strategy_changed?
          ocr_strategy != item.ocr_strategy
        end
      end
    end
  end
end
