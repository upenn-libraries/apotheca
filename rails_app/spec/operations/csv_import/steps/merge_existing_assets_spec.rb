# frozen_string_literal: true

describe CSVImport::Steps::MergeExistingAssets do
  describe '#call' do
    subject(:result) { described_class.new.call(data, item) }

    let(:item) { persist(:item_resource, asset_ids: [asset.id]) }
    let(:asset) { persist(:asset_resource, :with_image_file, :with_metadata, :with_transcription) }
    let(:data) { build(:normalized_csv_data, :update, uuid: item.id, assets: assets_data) }

    let(:assets_data) do
      { storage: 'sceti_digitized', arranged: [{ filename: asset.original_filename }] }
    end

    context 'when item is not provided' do
      let(:data) { build(:normalized_csv_data, :create) }

      it 'is successful and does not change data' do
        expect(result).to be_success
        expect(result.success.dig(:assets, :arranged, 0)).to include(data.dig(:assets, :arranged, 0))
      end
    end

    context 'when new asset present' do
      let(:assets_data) do
        { storage: 'sceti_digitized', arranged: [{ filename: asset.original_filename }, { filename: 'new.tif' }] }
      end

      it 'is successful and merges in data of found asset' do
        expect(result).to be_success
        expect(result.success.dig(:assets, :arranged)).to eq(
          [{ id: asset.id.to_s, filename: asset.original_filename, optimistic_lock_token: asset.optimistic_lock_token },
           { filename: 'new.tif' }]
        )
      end
    end

    context 'when all the data is different' do
      let(:assets_data) do
        {
          storage: 'sceti_digitized',
          path: ['trade_card/updated'],
          arranged: [{
            filename: asset.original_filename,
            label: 'New label',
            annotations: [{ text: 'New annotation' }],
            transcriptions: [{ contents: 'New transcription', mime_type: 'text/plain' }]
          }]
        }
      end

      it 'leaves all the data present' do
        expect(result).to be_success
        expect(result.success.dig(:assets, :arranged, 0)).to eq(data.dig(:assets, :arranged, 0))
      end
    end

    context 'when label is the same' do
      let(:assets_data) do
        {
          arranged: [{
            filename: asset.original_filename,
            label: asset.label,
            annotations: [{ text: 'New annotation' }],
            transcriptions: [{ contents: 'New transcription', mime_type: 'text/plain' }]
          }]
        }
      end

      it 'removes the label' do
        expect(result).to be_success
        expect(result.success.dig(:assets, :arranged, 0)).not_to include(label: asset.label)
      end
    end

    context 'when annotation data is the same' do
      let(:assets_data) do
        {
          arranged: [{
            filename: asset.original_filename,
            label: asset.label,
            annotations: asset.annotations.map(&:to_json_export),
            transcriptions: [{ contents: 'New transcription', mime_type: 'text/plain' }]
          }]
        }
      end

      it 'removes the annotation' do
        expect(result).to be_success
        expect(
          result.success.dig(:assets, :arranged, 0)
        ).not_to include(annotations: asset.annotations.map(&:to_json_export))
      end
    end

    context 'when transcription data is the same' do
      let(:assets_data) do
        {
          arranged: [{
            filename: asset.original_filename,
            label: asset.label,
            annotations: [{ text: 'New annotation' }],
            transcriptions: asset.transcriptions.map(&:to_json_export)
          }]
        }
      end

      it 'removes the transcription' do
        expect(result).to be_success
        expect(
          result.success.dig(:assets, :arranged, 0)
        ).not_to include(transcriptions: asset.transcriptions.map(&:to_json_export))
      end
    end

    context 'when file is the same' do
      let(:assets_data) do
        {
          storage: 'sceti_digitized',
          path: ['trade_card/original'],
          arranged: [{ filename: 'front.tif', path: 'trade_card/original/front.tif' }]
        }
      end

      it 'removes the path' do
        expect(result).to be_success
        expect(result.success.dig(:assets, :arranged, 0)).not_to include(path: 'trade_card/original/front.tif')
      end
    end
  end
end
