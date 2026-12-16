# frozen_string_literal: true

describe CSVImport::Steps::NormalizeAssetAttributes do
  describe '#call' do
    let(:result) { described_class.new.call(data) }

    context 'when assets are present' do
      let(:data) { create(:normalized_csv_data, :create) }

      it 'correctly normalizes data' do
        expect(result).to be_success
        expect(result.success[:assets]).to match(
          {
            arranged: [
              { filename: 'front.tif', label: 'Front',
                transcriptions: [{ mime_type: 'text/plain', contents: 'Importers' }] },
              { filename: 'back.tif',  label: 'Back', annotations: [{ text: 'mostly blank' }] }
            ],
            storage: 'sceti_digitized',
            path: ['trade_card/original']
          }
        )
      end
    end

    context 'when asset are not present' do
      let(:data) { create(:normalized_csv_data, :update) }

      it 'is successful' do
        expect(result).to be_success
      end
    end
  end
end
