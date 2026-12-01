# frozen_string_literal: true

module CSVImport
  # Validates data provided by user. Avoids doing expensive lookups and does not modify the data.
  class Validate < Operation
    skip_prepending

    def call(data)
      contract = case data[:action]
                 when 'create'
                   Validations::CreateContract.new
                 when 'update'
                   Validations::UpdateContract.new
                 else
                   Validations::BaseContract.new
                 end

      result = contract.call(data)

      if result.success?
        Success(data)
      else
        Failure(error: :validation_failed, details: error_messages(result.errors))
      end
    end

    # Convert errors from dry-validation into error messages that can be passed on to the user.
    #
    # The path of an error is converted to what the field would look like in the CSV. For example,
    #    [:descriptive_metadata, :notes, 0, :value] would be converted to 'metadata.notes[1].value'.
    #
    # @param errors [Dry::Validation::MessageSet] errors from dry-validation
    # @return [Array<String>] error messages
    def error_messages(errors)
      errors.map do |e|
        path = e.path.reduce do |path, field|
          field.is_a?(Integer) ? "#{path}[#{field + 1}]" : "#{path}.#{field}"
        end

        [path, e.text].compact.join(' ')
      end
    end
  end
end
