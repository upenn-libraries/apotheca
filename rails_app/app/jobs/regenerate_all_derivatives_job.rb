# frozen_string_literal: true

# Job to regenerate derivatives for all of an Item's child Assets and then publish the Item (which will also
# regenerates the IIIF manifest and PDF). Publish action to regenerate Item-level derivatives will
# only be run if the Item has been previously published.
class RegenerateAllDerivativesJob < OperationJob
  include Sidekiq::Job

  sidekiq_options queue: :medium

  def operation(item_id, updated_by)
    Item::RegenerateAllDerivatives.call(id: item_id, updated_by: updated_by)
  end
end
