# frozen_string_literal: true

module CSVImport
  module Validations
    # Validations for CSV Imports that are updating an Item.
    class UpdateContract < BaseContract
      schema(BASE_SCHEMA) do
        required(:action).value(eql: UPDATE)
      end

      rule(:uuid, :unique_identifier) do
        uuid = values[:uuid]
        unique_identifier = values[:unique_identifier]

        if uuid.present? && unique_identifier.present?
          base.failure('uuid and unique_identifier cannot both be provided')
        elsif unique_identifier.present?
          key(:unique_identifier).failure('is invalid') unless find_item(unique_identifier)
        elsif uuid.present?
          key(:uuid).failure('is invalid') unless find_item(uuid)
        else
          base.failure('uuid or unique_identifier must be provided')
        end
      end
    end
  end
end
