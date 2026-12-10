# frozen_string_literal: true

module CSVImport
  module Validations
    # Validations for CSV Imports that are creating an Item.
    class CreateContract < BaseContract
      schema(BASE_SCHEMA) do
        required(:action).filled(eql: CREATE)
        required(:human_readable_name).value(:filled?, :str?)
      end

      rule(:unique_identifier) do
        key.failure('already assigned to an item') if key? && find_item_by_unique_identifier(value)
        key.failure('is not minted') if key? && !ark_exists?(value)
      end

      rule(:metadata) do
        unless value&.dig(:title, 0, :value).present? || value&.dig(:bibnumber, 0, :value).present?
          key.failure('missing required fields (bibnumber or title)')
        end
      end

      rule(assets: :storage) do
        key.failure('is required') unless key? && value.present?
      end

      rule(assets: :path) do
        key.failure('is required') unless key? && value.present?
      end

      rule(assets: :arranged) do
        base.failure('arranged assets are required') if !key? || value.compact.empty?
      end

      rule(:thumbnail) do
        key.failure('does not exist') if key? && !values.dig(:assets, :arranged)&.find { |a| a[:filename] == value }
      end

      # Queries EZID to check if a given ark already exists.
      #
      # @return true if ark exists
      # @return false if ark does not exist
      def ark_exists?(ark)
        Ezid::Identifier.find(ark)
        true
      rescue StandardError
        false
      end
    end
  end
end
