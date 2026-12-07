# frozen_string_literal: true

module CSVImport
  module Validations
    # Validations for all CSV Imports.
    class BaseContract < Dry::Validation::Contract
      CREATE = 'create'
      UPDATE = 'update'

      # Raises error if invalid keys are providing
      config.validate_keys = true

      # Configuring custom error messages
      config.messages.load_paths << Rails.root.join('config/locales/dry_validation.en.yml')

      BASE_SCHEMA = Dry::Schema.define do
        # Required in all CSV imports
        required(:action).filled(included_in?: [CREATE, UPDATE])
        required(:imported_by).value(:filled?, :str?)

        # Optional top-level fields (if required in certain cases rules must be set)
        optional(:unique_identifier).maybe(:string)
        optional(:uuid).maybe(:string)
        optional(:human_readable_name).maybe(:string)
        optional(:publish).filled(:bool)
        optional(:internal_notes).maybe(array[:string])
        optional(:thumbnail).maybe(:string)
        optional(:ocr_strategy).maybe(included_in?: [DerivativeService::Asset::Generator::Image::OCR::PRINT_MATERIAL])

        # Descriptive metadata
        optional(:metadata).hash do
          ItemResource::DescriptiveMetadata::Fields::CONFIG.each do |field, type|
            optional(field).array(:hash) do
              optional(:value).maybe(:string)

              case type
              when :term
                optional(:uri).maybe(:string)
              when :name
                optional(:uri).maybe(:string)
                optional(:role).hash do
                  optional(:value).maybe(:string)
                  optional(:uri).maybe(:string)
                end
              end
            end
          end
        end

        # Structural metadata
        optional(:structural).hash do
          optional(:viewing_direction).maybe(included_in?: ItemChangeSet::StructuralMetadataChangeSet::VIEWING_DIRECTIONS)
          optional(:viewing_hint).maybe(included_in?: ItemChangeSet::StructuralMetadataChangeSet::VIEWING_HINTS)
        end

        # Assets
        optional(:assets).hash do
          optional(:storage).maybe(included_in?: WorkingStorage.all.keys)
          optional(:path).value(array[:string])
          optional(:arranged).array(:hash) do
            optional(:filename).maybe(:string)
            optional(:label).maybe(:string)
            optional(:annotation).value(array[:string])
            optional(:transcription).value(array[:string])
          end
          optional(:unarranged).array(:hash) do
            optional(:filename).maybe(:string)
            optional(:label).maybe(:string)
            optional(:annotation).value(array[:string])
            optional(:transcription).value(array[:string])
          end
        end
      end

      schema(BASE_SCHEMA)

      rule(assets: :arranged) do
        base.failure('arranged assets missing filename(s)') if key? && value.any? { |a| a[:filename].blank? }
      end

      rule(assets: :unarranged) do
        base.failure('unarranged assets missing filename(s)') if key? && value.any? { |a| a[:filename].blank? }
      end

      rule(metadata: :bibnumber) do
        bibnumber = value&.dig(0, :value)

        key.failure('is malformed') if bibnumber.present? && !MMSIDValidator::MMS_ID_VALIDITY_REGEX.match?(bibnumber)
      end

      # Find item by unique_identifier or uuid.
      #
      # @param id [String] unique_identifier or uuid
      # @return [ItemResource] if found resource
      # @return [nil] if not found
      def find_item(id)
        case Item::Find.call(id)
        in Dry::Monads::Success[item]
          item
        in Dry::Monads::Failure
          nil
        end
      end
    end
  end
end
