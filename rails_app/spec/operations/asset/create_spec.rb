# frozen_string_literal: true

describe Asset::Create do
  describe '#call' do
    let(:derivative_generation) { :later }
    let(:operation) { described_class.new(derivative_generation) }
    let(:asset) { result.value! }

    context 'when all required attributes present' do
      let(:result) do
        operation.call(label: 'Front', created_by: 'initiator@example.com')
      end

      include_examples 'creates a resource event', :create_asset, 'initiator@example.com', true do
        let(:resource) { asset }
      end

      it 'is successful' do
        expect(result.success?).to be true
      end

      it 'creates a new Asset resource' do
        expect(asset).to be_a AssetResource
      end

      it 'sets attributes' do
        expect(asset.label).to eql 'Front'
      end

      it 'sets updated_by' do
        expect(asset.updated_by).to eql 'initiator@example.com'
      end

      it 'does not add preservation event' do
        expect(asset.preservation_events.count).to be 0
      end
    end

    context 'when creating an asset with an original_filename' do
      let(:result) do
        operation.call(original_filename: original_filename, label: 'Front', created_by: 'admin@example.com')
      end
      let(:original_filename) { 'front.tif' }

      it 'is successful' do
        expect(result.success?).to be true
      end

      it 'creates new Asset resource' do
        expect(asset).to be_a AssetResource
      end

      it 'sets original_filename' do
        expect(asset.original_filename).to eql original_filename
      end

      it 'adds preservation event' do
        expect(asset.preservation_events.count).to be 1
        expect(asset.preservation_events.first.event_type.to_s).to eql Premis::Events::FILENAME_CHANGE.uri
      end
    end

    context 'with a file' do
      let(:derivative_generation) { :now }
      let(:file) do
        ActionDispatch::Http::UploadedFile.new(
          tempfile: File.open(file_fixture('files/trade_card/original/front.tif')),
          filename: 'front.tif'
        )
      end
      let(:result) do
        operation.call(file: file, label: 'Front', created_by: 'initiator@example.com', ocr_language: ['en'],
                       ocr_strategy: 'printed', viewing_direction: 'left-to-right', expected_checksum: nil)
      end

      it 'calls the update operation with expected attributes' do
        update_operation = Asset::Update.new(derivative_generation)
        allow(Asset::Update).to receive(:new).with(derivative_generation).and_return(update_operation)
        allow(update_operation).to receive(:call).and_call_original
        result
        expect(update_operation).to have_received(:call).with(file: file, id: result.value!.id,
                                                              updated_by: 'initiator@example.com',
                                                              ocr_language: ['en'],
                                                              ocr_strategy: 'printed',
                                                              viewing_direction: 'left-to-right')
      end

      it 'is successful' do
        expect(result.success?).to be true
      end

      context 'when adding the file fails' do
        let(:file) do
          ActionDispatch::Http::UploadedFile.new tempfile: file_fixture('files/trade_card/original/front.tif')
        end
        let(:asset) { persist(:asset_resource) }

        it 'is a failure' do
          expect(result.failure?).to be true
          expect(result.failure[:error]).to eq(:no_original_filename)
        end

        it 'purges the asset' do
          allow(Valkyrie::MetadataAdapter.find(:postgres_solr_persister).persister).to receive(:save).and_return(asset)
          allow(Asset::Purge).to receive(:call).with(asset.id).and_call_original
          result
          expect(Asset::Purge).to have_received(:call).with(asset.id).once
        end
      end
    end
  end
end
