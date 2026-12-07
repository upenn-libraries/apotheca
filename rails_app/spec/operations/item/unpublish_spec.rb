# frozen_string_literal: true

describe Item::Unpublish do
  describe '#call' do
    let(:operation) { described_class.new }
    let(:result) { operation.call(item.id.to_s, 'initiator@example.com') }
    let(:updated_item) { result.value! }
    let(:item) { persist(:item_resource, :published) }

    context 'with successful unpublish request' do
      include_context 'with successful unpublish request'

      include_examples 'creates a resource event', :unpublish_item, 'initiator@example.com', false do
        let(:resource) { updated_item }
      end

      it 'is successful' do
        expect(result.success?).to be true
      end

      it 'unpublishes item' do
        result
        expect(
          a_request(:post, publishing_endpoint.webhook_url).with(body: hash_including(event: 'unpublish'))
        ).to have_been_made
      end

      it 'sets published flag to false' do
        expect(updated_item).to have_attributes(published: false)
      end
    end

    context 'with unsuccessful unpublish request' do
      include_context 'with unsuccessful unpublish request'

      it 'fails with expected message' do
        expect(result.failure?).to be true
        expect(result.failure).to include(error: :error_unpublishing_item,
                                          message: 'Request to publishing endpoint failed: Crazy Solr error')
      end
    end

    context 'when an error occurs after a successful unpublish request' do
      include_context 'with successful unpublish request'
      include_context 'with successful publish request'

      let(:change_set) { ItemChangeSet.new(item) }

      before do
        allow(ItemChangeSet).to receive(:new).and_return(change_set)
        allow(change_set).to receive(:valid?).and_return(false, true)
      end

      it 'fails with the expected message' do
        expect(result.failure?).to be true
        expect(result.failure).to include(error: :validation_failed,
                                          message: 'Validation failed.',
                                          change_set: change_set)
      end

      it 'republishes the item' do
        allow(Item::Publish).to receive(:call).and_call_original
        result
        rollback = Query.postgres.find_by(id: item.id)
        expect(Item::Publish).to have_received(:call).once
        expect(rollback.published).to be true
      end
    end
  end
end
