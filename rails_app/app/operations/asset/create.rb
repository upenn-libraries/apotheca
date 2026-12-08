# frozen_string_literal: true

module Asset
  # Operation to create an Asset.
  class Create < Operation
    # @param derivative_generation [Symbol] whether derivative generation should be run :now or :later if file provided
    def initialize(derivative_generation = :later)
      @derivative_generation = derivative_generation
    end

    # Creating, validating, and persisting a new AssetResource.
    #
    # @param attributes [Hash] attributes to use when creating AssetChangeSet
    def call(file: nil, **attributes)
      change_set = step create_change_set(**attributes)
      step set_updated_by(change_set)
      step add_preservation_events(change_set)
      step validate(change_set)
      resource = step save(change_set)

      record_event(resource)

      resource = step add_file(id: resource.id, change_set: change_set, file: file) if file

      resource
    end

    # @param id [String] asset id
    # @param file [ActionDispatch::Http::UploadedFile, WorkingStorage::File, nil]
    # @param change_set [AssetChangeSet]
    def add_file(id:, file:, change_set:)
      update_result = Update.new(@derivative_generation).call(id: id, file: file, updated_by: change_set.updated_by,
                                                              **change_set.virtual_properties.compact)
      Purge.call(id) if update_result.failure?
      update_result
    end

    def record_event(resource)
      ResourceEvent.record_event_for(resource: resource, event_type: :create_asset)
    end
  end
end
