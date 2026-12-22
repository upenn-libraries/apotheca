# frozen_string_literal: true

module Resource
  module Steps
    # Validates ChangeSet.
    class Validate
      include Dry::Monads[:result]

      # Validates ChangeSet.
      #
      # @param change_set [Valkyrie::ChangeSet]
      def call(change_set)
        if change_set.valid?
          Success(change_set)
        else
          Failure(error: :validation_failed,
                  change_set: change_set,
                  details: change_set.try(:errors).try(:full_messages))
        end
      end
    end
  end
end
