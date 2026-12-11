# frozen_string_literal: true

describe Item::Find do
  let(:operation) { described_class.new }

  describe '#call' do
    let(:item) { persist(:item_resource) }

    context 'when looking up item with unique_identifier' do
      context 'when unique_identifier valid' do
        let(:result) { operation.call(item.unique_identifier) }

        it 'returns success' do
          expect(result.success?).to be true
          expect(result.success.id).to eq item.id
        end
      end

      context 'when unique_identifier invalid' do
        let(:result) { operation.call('ark://9999') }

        it 'returns failure' do
          expect(result.failure?).to be true
          expect(result.failure).to include(error: :resource_not_found, message: 'Item not found.')
        end
      end
    end

    context 'when looking up item uuid' do
      context 'when uuid valid' do
        let(:result) { operation.call(item.id) }

        it 'returns success' do
          expect(result.success?).to be true
          expect(result.success.id).to eq item.id
        end
      end

      context 'when uuid invalid' do
        let(:result) { operation.call('12345') }

        it 'returns failure' do
          expect(result.failure?).to be true
          expect(result.failure).to include(error: :resource_not_found, message: 'Item not found.')
        end
      end
    end
  end
end
