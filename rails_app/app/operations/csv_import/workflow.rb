# frozen_string_literal: true

module CSVImport
  # Operation used to process a CSV import from start to finish.
  class Workflow < Operation
    # Normalize, validate, preprocess and process a CSV Import.
    #
    # @param data [Hash] data in one row of the CSV import
    def call(data)
      # Normalize and coherses the data so it is easier to validate.
      data = step normalize(data)

      # Validates the data provided. Avoids doing any expensive lookups.
      data = step validate(data)

      # Starts processing the data by performing expensive lookups and further validating the data.
      data = step preprocess(data)

      # Creates and updates items and child assets.
      step process(data)
    end

    private

    # @see CSVImport::Normalize#call
    def normalize(data)
      Normalize.call(data)
    end

    # @see CSVImport::Validate#call
    def validate(data)
      Validate.call(data)
    end

    # @see CSVImport::PreProcess#call
    def preprocess(data)
      PreProcess.call(data)
    end

    # @see CSVImport::Process#call
    def process(data)
      Process.call
    end
  end
end