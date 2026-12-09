# frozen_string_literal: true

module CSVImport
  class Load # Workflow
    # @param data [Hash] data in one row of the CSV import
    def call(data)
      # normalize data to a structure that is easier for us to validate
      # any data cohersion needed before validation can happen here
      # will return failure if it cannot normalize the data properly
      data = step normalize(data)

      # data validation for the data provided by the user
      # does not do expensive lookups
      # does not change data
      data = step validate(data)

      # starts processing data
      # resolves the storage path for each file referenced
      # looks up alma metadata to extract ocr data
      # looks up item and merges asset data (if doing a update)
      # return new data structure
      data = step preprocess(data)

      # Creates and updates items and child assets
      step process(data)
    end

    private

    def normalize(data)
      Normalize.call(data)
    end

    def validate(data)
      Validate.call(data)
    end

    def preprocess(data)
      PreProcess.call(data)
    end

    def process(data)
      ## process
      # create assets
      data = create_assets(data) # assets get added to data hash?

      # create item
      item = create_item(data, assets)

      # publish item, if requested
    end
  end
end