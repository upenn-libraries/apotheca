# frozen_string_literal: true

module CSVImport
  # Normalize and coerce CSV data before running validations. Will return failure when data cannot be normalized properly.
  class Normalize < Operation
    # @param data [Hash]
    def call(data)
      data = step normalize_publish(data)
      step normalize_assets(data)
    end

    # Coerce Item publish option into a boolean.
    #
    # @param data [Hash]
    # @return [Hash]
    def normalize_publish(data)
      data[:publish] = data.fetch(:publish, 'false').casecmp('true').zero? if data.key?(:publish)

      Success(data)
    end

    # Normalize Asset data to one data structure. Asset information can be provided in different structures. This
    # step will convert data from the `shortened` format to the `extended` format.
    #
    #   Extended: { arranged: [ { filename: 'file1.tif', label: '1' }, { filename: 'file2.tif', label: '2' }],
    #               unarranged: [ { filename: 'reference_shot.tif' }] }
    #   Shortened: { arranged_filenames: 'file1.tif;file2.tif', unarranged_filenames: 'reference_shot.tif' }
    #
    # @param data [Hash]
    # @return [Hash]
    def normalize_assets(data)
      assets = data.fetch(:assets, [])

      return Success(data) if assets.blank?
      return Failure(error: :invalid_asset_structure) if invalid_asset_structure?(assets)

      %i[arranged unarranged].each do |key|
        filenames = assets.delete(:"#{key}_filenames")
        next if filenames.blank?

        assets[key] = filenames.split(';').map(&:strip).map { |f| { filename: f } }
      end

      data[:assets] = assets

      Success(data)
    end

    private

    # Checking if arranged/unarranged keys are provided with arranged_filename/unarranged_filename keys.
    #
    # @param assets [Hash]
    # @return [Boolean]
    def invalid_asset_structure?(assets)
      (assets[:arranged] || assets[:unarranged]) && (assets[:arranged_filenames] || assets[:unarranged_filenames])
    end
  end
end
