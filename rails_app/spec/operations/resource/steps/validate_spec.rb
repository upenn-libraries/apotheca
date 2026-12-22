# frozen_string_literal: true

describe Resource::Steps::Validate do
  describe '#call' do
    let(:validate_step) { described_class.new }

    context 'when resource contains validation errors' do
      subject(:result) { validate_step.call(change_set) }

      let(:change_set) { AssetChangeSet.new(AssetResource.new) }

      it { is_expected.to be_failure }

      it 'returns error messages' do
        expect(result.failure).to include(
          error: :validation_failed,
          change_set: be_a(Valkyrie::ChangeSet),
          details: [
            "Created by can't be blank", "Updated by can't be blank", 'Created by is invalid', 'Updated by is invalid'
          ]
        )
      end
    end
  end
end
