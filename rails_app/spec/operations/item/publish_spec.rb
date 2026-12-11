# frozen_string_literal: true

describe Item::Publish do
  describe '#call' do
    include_context 'with successful publish request'

    let(:operation) { described_class.new }
    let(:result) { operation.call(item.id.to_s, 'initiator@example.com') }
    let(:updated_item) { result.value! }

    context 'when iiif-compatible assets are present' do
      include_context 'with successful publish request'

      let(:item) { persist(:item_resource, :with_full_assets_all_arranged) }

      include_examples 'creates a resource event', :publish_item, 'initiator@example.com', false do
        let(:resource) { updated_item }
      end

      it 'is successful' do
        expect(result.success?).to be true
      end

      it 'generated IIIF manifest' do
        expect(updated_item.iiif_manifest).to have_attributes(type: 'iiif_manifest',
                                                              generated_at: be_a(DateTime),
                                                              mime_type: 'application/json',
                                                              file_id: be_a(Valkyrie::ID))
      end

      it 'generated pdf' do
        expect(updated_item.pdf).to have_attributes(type: 'pdf', generated_at: be_a(DateTime),
                                                    mime_type: 'application/pdf', file_id: be_a(Valkyrie::ID))
      end

      it 'publishes item' do
        result
        expect(
          a_request(:post, publishing_endpoint.webhook_url).with(body: hash_including(event: 'publish'))
        ).to have_been_made
      end

      it 'adds expected publishing attributes' do
        expect(updated_item).to have_attributes(published: true, first_published_at: be_a(DateTime),
                                                last_published_at: be_a(DateTime))
      end
    end

    context 'when no iiif-compatible assets are present' do
      include_context 'with successful publish request'

      let(:item) do
        asset = persist(:asset_resource, :with_pdf_file)
        persist(:item_resource, asset_ids: [asset.id], thumbnail_asset_id: asset.id,
                                structural_metadata: { arranged_asset_ids: [asset.id] })
      end

      include_examples 'creates a resource event', :publish_item, 'initiator@example.com', false do
        let(:resource) { updated_item }
      end

      it 'is successful' do
        expect(result.success?).to be true
      end

      it 'does not generate an IIIF manifest' do
        expect(updated_item.derivatives.find(&:iiif_manifest)).to be_nil
      end

      it 'does not generate a pdf' do
        expect(updated_item.derivatives.find(&:pdf)).to be_nil
      end

      it 'publishes item' do
        result
        expect(
          a_request(:post, publishing_endpoint.webhook_url).with(body: hash_including(event: 'publish'))
        ).to have_been_made
      end

      it 'adds expected publishing attributes' do
        expect(updated_item).to have_attributes(published: true, first_published_at: be_a(DateTime),
                                                last_published_at: be_a(DateTime))
      end
    end

    context 'when publishing endpoint responds with error' do
      include_context 'with unsuccessful publish request'

      context 'with unpublished item' do
        let(:item) { persist(:item_resource, :with_full_assets_all_arranged) }

        it 'fails with expected message' do
          expect(result.failure?).to be true
          expect(result.failure).to include(error: :error_publishing_item,
                                            message: 'Request to publishing endpoint failed: Crazy Solr error')
        end

        it 'cleans up derivatives' do
          allow(Valkyrie::StorageAdapter).to receive(:delete).and_call_original
          result
          derivative_count = ItemResource::DERIVATIVE_TYPES.count
          expect(Valkyrie::StorageAdapter).to have_received(:delete).exactly(derivative_count).times
        end
      end

      context 'with published item' do
        let(:item) { persist(:item_resource, :with_full_assets_all_arranged, :with_derivatives, :published) }

        it 'fails with expected message' do
          expect(result.failure?).to be true
          expect(result.failure).to include(error: :error_publishing_item,
                                            message: 'Request to publishing endpoint failed: Crazy Solr error')
        end

        it 'does not clean up derivatives' do
          allow(Valkyrie::StorageAdapter).to receive(:delete).and_call_original
          result
          expect(Valkyrie::StorageAdapter).not_to have_received(:delete)
        end
      end
    end

    context 'when an error occurs after a successful publish request' do
      include_context 'with successful publish request'
      let(:change_set) { ItemChangeSet.new(item) }

      before do
        allow(ItemChangeSet).to receive(:new).and_return(change_set)
        allow(change_set).to receive(:valid?).and_return(false, true)
      end

      context 'with an unpublished item' do
        let(:item) { persist(:item_resource, :with_full_assets_all_arranged) }

        it 'fails with expected message' do
          expect(result.failure?).to be true
          expect(result.failure).to include(error: :validation_failed,
                                            message: 'Validation failed.',
                                            change_set: change_set)
        end

        it 'cleans up derivatives' do
          allow(Valkyrie::StorageAdapter).to receive(:delete).and_call_original
          result
          derivative_count = ItemResource::DERIVATIVE_TYPES.count
          expect(Valkyrie::StorageAdapter).to have_received(:delete).exactly(derivative_count).times
        end

        it 'rolls back the publish' do
          allow(Item::Unpublish).to receive(:call).and_call_original
          result
          rollback = Query.postgres.find_by(id: item.id)
          expect(Item::Unpublish).to have_received(:call).once
          expect(rollback.published).to be false
        end
      end

      context 'with a published item' do
        let(:item) { persist(:item_resource, :with_full_assets_all_arranged, :with_derivatives, :published) }

        it 'fails with expected message' do
          expect(result.failure?).to be true
          expect(result.failure).to include(error: :validation_failed,
                                            message: 'Validation failed.',
                                            change_set: change_set)
        end

        it 'does not delete derivatives' do
          allow(Valkyrie::StorageAdapter).to receive(:delete).and_call_original
          result
          expect(Valkyrie::StorageAdapter).not_to have_received(:delete)
        end

        it 'does not roll back the publish' do
          allow(Item::Unpublish).to receive(:call).and_call_original
          result
          expect(Item::Unpublish).not_to have_received(:call)
        end
      end
    end
  end
end
