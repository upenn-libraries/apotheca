# frozen_string_literal: true

describe CSVImport::PreProcess do
  let(:operation) { described_class.new }

  describe '#call' do
    let(:result) { operation.call(data) }

    context 'when providing assets files in storage' do
      let(:data) { build(:normalized_csv_data, :create) }

      it 'is successful' do
        expect(result.success?).to be true
      end

      it 'adds in file paths' do
        expect(result.value!).to include(
          assets: {
            arranged: [
              { filename: 'front.tif', label: 'Front', transcription: ['Importers'], path: 'trade_card/original/front.tif' },
              { filename: 'back.tif',  label: 'Back', annotation: ['mostly blank'], path: 'trade_card/original/back.tif' },
            ],
          }
        )
      end
    end

    context 'when files were not found in storage' do
      let(:data) { build(:normalized_csv_data, :create, assets: { arranged: [{ filename: 'invalid.tif' }]}) }

    end

    context 'when duplicate files were found in storage' do
      let(:data) do
        build(:normalized_csv_data, :create)
          .deep_merge(assets: { paths: ['trade_card/original', 'trade_card/original'] })
      end

      it 'fails with expected message' do
        expect(result.failure?).to be false
        expect(result.failure).match(error: :duplicate,
                                     message: 'duplicate filenames found in storage location: back.tif, front.tif',
                                     duplicate_files: [''])
      end

    end
  end

end