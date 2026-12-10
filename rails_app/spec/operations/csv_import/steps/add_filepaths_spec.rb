# frozen_string_literal: true

describe CSVImport::Steps::AddFilepaths do
  let(:step) { described_class.new }

  describe '#call' do
    let(:result) { step.call(data) }

    context 'when providing assets files in storage' do
      let(:data) { build(:normalized_csv_data, :create) }

      it 'is successful' do
        expect(result.success?).to be true
      end

      it 'adds in file paths' do
        expect(result.success).to include(
          assets: {
            arranged: [
              { filename: 'front.tif', label: 'Front', transcription: ['Importers'],
                path: 'trade_card/original/front.tif' },
              { filename: 'back.tif',  label: 'Back', annotation: ['mostly blank'],
                path: 'trade_card/original/back.tif' }
            ]
          }
        )
      end
    end

    context 'when files were not found in storage' do
      let(:data) { build(:normalized_csv_data, :create, assets: { arranged: [{ filename: 'invalid.tif' }] }) }

      it 'is successful' do
        expect(result.success?).to be true
      end

      it 'does not change asset data' do
        expect(result.success[:assets]).to match(data[:assets])
      end
    end

    context 'when duplicate files were found in storage' do
      let(:data) do
        build(:normalized_csv_data, :create)
          .deep_merge(assets: { paths: ['trade_card/original', 'trade_card/original'] })
      end

      it 'fails with expected message' do
        expect(result.failure?).to be true
        expect(result.failure).to match(error: :duplicate_files_found,
                                        message: 'Duplicate filenames found in storage for invalid.tif')
      end
    end
  end
end
