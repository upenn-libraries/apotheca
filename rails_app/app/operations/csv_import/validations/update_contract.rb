# frozen_string_literal: true

module CSVImport
  module Validations
    # Validations for CSV Imports that are updating an Item.
    class UpdateContract < BaseContract
      schema(BASE_SCHEMA) do
        required(:action).value(eql: UPDATE)
        optional(:id).maybe(:string)
      end

      rule(:id, :unique_identifier) do
        id = values[:id]
        unique_identifier = values[:unique_identifier]

        if id.present? && unique_identifier.present?
          base.failure('id and unique_identifier cannot both be provided')
        elsif unique_identifier.present?
          key(:unique_identifier).failure('is invalid') unless find_item(unique_identifier)
        elsif id.present?
          key(:id).failure('is invalid') unless find_item(id)
        else
          base.failure('id or unique_identifier must be provided')
        end
      end
    end
  end
end
