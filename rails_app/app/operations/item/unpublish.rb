# frozen_string_literal: true

module Item
  # Operation to unpublish an item
  class Unpublish < Operation
    # @param endpoint [PublishingEndpoint]
    def initialize(endpoint = PublishingEndpoint.digital_collections)
      @endpoint = endpoint
    end

    # Unpublishing item from consumer applications.
    #
    # @param id [String] item uuid
    # @param updated_by [String] email of user publishing item
    def call(id, updated_by)
      resource = step find_item(id)
      change_set = step create_change_set(resource: resource, updated_by: updated_by)
      step unpublish(change_set)
      step validate(change_set)
      resource = step save(change_set)

      record_event(resource)

      resource
    end

    # @param change_set [ItemChangeSet]
    def unpublish(change_set)
      return Success(change_set) if Settings.publish.skip

      change_set.published = false
      send_unpublish_request(change_set, @endpoint)
    rescue StandardError => e
      Failure(error: :error_unpublishing_item, exception: e, change_set: change_set)
    end

    def record_event(resource)
      ResourceEvent.record_event_for(resource: resource, event_type: :unpublish_item, json: false)
    end

    private

    # @param error [Symbol]
    # @return [Boolean]
    def error_after_unpublish?(error)
      error.in?(%i[validation_failed error_saving_resource])
    end

    # @param failure [Dry::Monads::Result::Failure]
    def on_failure(failure)
      return super(failure) unless error_after_unpublish?(failure[:error])

      Item::Publish.call(failure[:change_set].id.to_s, Settings.system_user)

      super(failure)
    end
  end
end
