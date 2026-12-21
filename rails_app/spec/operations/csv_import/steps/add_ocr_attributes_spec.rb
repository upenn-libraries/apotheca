# frozen_string_literal: true

describe CSVImport::Steps::AddOCRAttributes do
  let(:result) { described_class.new.call(data, alma_metadata, item) }
  let(:alma_metadata) { {} }
  let(:item) { nil }

  context 'with printed ocr strategy' do
    let(:data) { build(:normalized_csv_data, :create, :printed) }

    it 'adds top-level OCR attribute to the data' do
      expect(result).to be_success
      expect(result.value!).to include(ocr: {
                                         ocr_language: ['eng'],
                                         ocr_strategy: 'printed',
                                         viewing_direction: 'left-to-right'
                                       })
    end
  end

  context 'with no printed ocr strategy' do
    let(:data) { build(:normalized_csv_data, :create) }

    it 'returns the data without OCR attributes' do
      expect(result).to be_success
      expect(result.value!).to eq(data)
    end
  end

  context 'with a change in OCR attributes' do
    let(:data) { build(:normalized_csv_data, :update, ocr_strategy: 'handwritten') }
    let(:item) { persist(:item_resource, :ocrable) }

    it 'flags asset derivatives for regeneration' do
      expect(result).to be_success
      expect(result.value!).to include(regenerate_asset_derivatives: true)
    end
  end

  context 'with no change in OCR attributes' do
    let(:data) do
      build(:normalized_csv_data, :update, :printed, metadata: item.descriptive_metadata.to_h,
                                                     structural: item.structural_metadata.to_h)
    end
    let(:item) { persist(:item_resource, :ocrable) }

    it 'does not flag derivatives for regeneration' do
      expect(result).to be_success
      expect(result.value!).not_to include(:regenerate_asset_derivatives)
    end
  end

  context 'with an error' do
    let(:data) { build(:normalized_csv_data, :create) }

    it 'fails' do
      allow(described_class::OCRAttributes).to receive(:new).and_raise('Something went wrong')
      expect(result.failure).to include(error: :error_when_adding_ocr_attributes)
      expect(result.failure[:exception].message).to eq('Something went wrong')
    end
  end
end
