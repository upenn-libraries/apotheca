# frozen_string_literal: true

module Item
  # Operation that publishes an item
  class Publish < Operation
    # @param endpoint [PublishingEndpoint]
    def initialize(endpoint = PublishingEndpoint.digital_collections)
      @endpoint = endpoint
    end

    # Publishing Item to consumer applications. As part of the publishing process the derivatives are regenerated.
    #
    # @param id [String] item uuid
    # @param updated_by [String] email of user publishing item
    def call(id, updated_by)
      resource = step find_item(id)

      change_set = step create_change_set(resource: resource, updated_by: updated_by)
      step generate_derivatives(change_set)
      step publish(change_set)
      step validate(change_set)

      resource = step save(change_set)

      record_event(resource)

      resource
    end

    # @param change_set [ItemChangeSet]
    def publish(change_set)
      add_published_values(change_set)

      return Success(change_set) if Settings.publish.skip

      send_publish_request(change_set, @endpoint)
    rescue StandardError => e
      Failure(error: :error_publishing_item, exception: e, change_set: change_set)
    end

    # @param resource [ItemResource]
    def record_event(resource)
      ResourceEvent.record_event_for(resource: resource, event_type: :publish_item, json: false)
    end

    private

    # @param change_set [ItemChangeSet]
    def add_published_values(change_set)
      publishing_at = DateTime.current

      change_set.first_published_at = publishing_at if change_set.first_published_at.blank?
      change_set.last_published_at = publishing_at
      change_set.published = true
    end

    # @param change_set [ItemChangeSet]
    def handle_failed_save(change_set)
      delete_derivatives(change_set)
      Item::Unpublish.call(change_set.id.to_s, Settings.system_user)
    end

    # @param change_set [ItemChangeSet]
    # @return [Boolean]
    def previously_published?(change_set)
      item = change_set.resource
      item.published && item.derivatives.present?
    end

    # @param failure [Dry::Monads::Result::Failure]
    def on_failure(failure)
      return super(failure) if failure[:change_set].nil? || previously_published?(failure[:change_set])

      case failure[:error]
      when :error_publishing_item
        delete_derivatives(failure[:change_set])
      when :error_saving_resource, :validation_failed
        handle_failed_save(failure[:change_set])
      end
      super(failure)
    end
  end
end
