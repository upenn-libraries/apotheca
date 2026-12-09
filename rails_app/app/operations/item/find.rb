# frozen_string_literal: true

module Item
  # Operation that finds an Item based on unique_identifier or uuid
  class Find < Operation
    ARK_PREFIX = 'ark:/'

    # Find Item.
    #
    # @param id [String, Valkyrie::ID] item uuid or unique_identifier
    def call(id)
      id = id.to_s if id.is_a?(Valkyrie::ID)

      if id.start_with?(ARK_PREFIX)
        step find_by_unique_identifier(id)
      else
        step find_item(id)
      end
    end

    # Looks up an Item based on unique_identifier.
    #
    # @param id [String] unique_identifier
    def find_by_unique_identifier(id)
      if (item = Query.postgres.custom_queries.find_by_unique_identifier(unique_identifier: id))
        Success(item)
      else
        Failure(error: :resource_not_found)
      end
    end
  end
end
