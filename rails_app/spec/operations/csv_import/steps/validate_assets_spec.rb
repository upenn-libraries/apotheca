# frozen_string_literal: true

describe CSVImport::Steps::ValidateAssets do
  describe '#call' do
    let(:result) { described_class.new.call(data, item) }
    let(:item) { nil }

    context 'with valid assets' do
      context 'when files and thumbnail are found' do
        let(:data) { build(:preprocessed_csv_data, :create, thumbnail: 'front.tif') }

        it 'returns success with the original data' do
          expect(result).to be_success
          expect(result.value!).to eq(data)
        end
      end

      context 'when thumbnail is found in existing assets' do
        let(:item) { persist(:item_resource, :with_full_asset) }
        let(:data) do
          assets = {
            arranged: [
              { filename: 'back.tif', label: 'Back', annotation: ['mostly blank'],
                path: 'trade_card/original/back.tif', id: 'uuid' }
            ]
          }
          build(:preprocessed_csv_data, assets: assets, thumbnail: 'front.tif')
        end

        it 'returns success with the original data' do
          expect(result).to be_success
          expect(result.value!).to eq(data)
        end
      end

      context 'when thumbnail is not provided in data' do
        let(:data) { build(:preprocessed_csv_data, :create) }

        it 'returns success with the original data' do
          expect(result).to be_success
          expect(result.value!).to eq(data)
        end
      end
    end

    context 'when an assets are missing an id and a path' do
      let(:data) { build(:normalized_csv_data, :create) }

      it 'returns a file_not_found failure' do
        expect(result).to be_failure
        expect(result.failure).to eq(error: :file_not_found, filenames: %w[front.tif back.tif])
      end
    end

    context 'when the thumbnail is not found' do
      let(:data) { build(:preprocessed_csv_data, :create, thumbnail: 'missing.tif') }

      it 'returns a thumbnail_does_not_exist failure' do
        expect(result).to be_failure
        expect(result.failure).to eq(error: :thumbnail_not_found)
      end
    end
  end
end
