# frozen_string_literal: true

# Job to generate or regenerate derivatives for an asset.
class RegenerateDerivativesJob < OperationJob
  sidekiq_options queue: :high

  def operation(asset_id, updated_by)
    Asset::RegenerateDerivatives.call(asset_id, updated_by)
  end
end
