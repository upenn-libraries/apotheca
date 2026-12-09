# frozen_string_literal: true

describe RegenerateAllDerivativesJob do
  let(:item) { persist(:item_resource, :with_full_assets_all_arranged, :published) }

  it_behaves_like 'OperationJob' do
    let(:args) { [item.id.to_s, item.updated_by] }
  end
end
