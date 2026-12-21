# frozen_string_literal: true

describe CSVImport::Steps::AddOCRAttributes::OCRAttributes do
  subject(:ocr_attributes) { described_class.new(data, alma_metadata, item) }

  let(:alma_metadata) { {} }
  let(:item) { nil }

  describe '#printed?' do
    context 'when ocr strategy is for print material' do
      let(:data) { build(:normalized_csv_data, :printed) }

      it { is_expected.to be_printed }
    end

    context 'when ocr strategy is not for print material' do
      let(:data) { build(:normalized_csv_data) }

      it { is_expected.not_to be_printed }
    end
  end

  describe '#ocr_strategy' do
    context 'when csv data contains ocr strategy' do
      let(:data) { build(:normalized_csv_data, :create, :printed) }

      it 'returns ocr strategy' do
        expect(ocr_attributes.ocr_strategy).to eq 'printed'
      end
    end

    context 'when csv data does not contain ocr strategy' do
      let(:data) { build(:normalized_csv_data) }
      let(:item) { build(:item_resource, :ocrable) }

      it 'falls back to item' do
        expect(ocr_attributes.ocr_strategy).to eq 'printed'
      end
    end

    context 'when ocr strategy does not exist' do
      let(:data) { build(:normalized_csv_data) }
      let(:item) { build(:item_resource) }

      it 'returns nil' do
        expect(ocr_attributes.ocr_strategy).to be_nil
      end
    end
  end

  describe '#viewing_direction' do
    context 'when csv data contains viewing_direction' do
      let(:data) { build(:normalized_csv_data, :create) }

      it 'returns viewing direction' do
        expect(ocr_attributes.viewing_direction).to eq 'left-to-right'
      end
    end

    context 'when csv data does not contain viewing direction' do
      let(:data) { build(:normalized_csv_data) }
      let(:item) { build(:item_resource, :ocrable) }

      it 'falls back to item' do
        expect(ocr_attributes.viewing_direction).to eq 'left-to-right'
      end
    end

    context 'when viewing direction does not exist' do
      let(:data) { build(:normalized_csv_data) }
      let(:item) { build(:item_resource) }

      it 'returns nil' do
        expect(ocr_attributes.viewing_direction).to be_nil
      end
    end
  end

  describe '#languages' do
    context 'when csv data contains languages' do
      let(:data) { build(:normalized_csv_data, :create) }

      it 'returns data with language attribute' do
        expect(ocr_attributes.languages).to eq(['eng'])
      end
    end

    context 'when csv data does not contain languages' do
      let(:data) { build(:normalized_csv_data) }
      let(:alma_metadata) { { language: [{ value: 'English' }] } }

      it 'falls back to alma metadata' do
        expect(ocr_attributes.languages).to eq(['eng'])
      end
    end

    context 'when alma metadata does not contain languages' do
      let(:data) { build(:normalized_csv_data) }
      let(:item) { build(:item_resource, :ocrable) }

      it 'falls back to item metadata' do
        expect(ocr_attributes.languages).to eq(['eng'])
      end
    end

    context 'with no language data' do
      let(:data) { build(:normalized_csv_data) }

      it 'is empty' do
        expect(ocr_attributes.languages).to be_empty
      end
    end
  end

  describe '#regenerate_asset_derivatives?' do
    context 'when there is no existing item' do
      let(:data) { build(:normalized_csv_data, :create, :printed) }

      it 'returns false' do
        expect(ocr_attributes.regenerate_asset_derivatives?).to be false
      end
    end

    context 'when OCR attributes have not changed' do
      let(:data) { build(:normalized_csv_data, :update) }
      let(:item) { persist(:item_resource) }

      it 'returns false' do
        expect(ocr_attributes.regenerate_asset_derivatives?).to be false
      end
    end

    context 'when OCR languages have changed' do
      let(:data) { build(:normalized_csv_data, :update, metadata: { language: [{ value: 'French' }] }) }
      let(:item) { persist(:item_resource, :ocrable) }

      it 'returns true' do
        expect(ocr_attributes.regenerate_asset_derivatives?).to be true
      end
    end

    context 'when OCR strategy has changed' do
      let(:data) { build(:normalized_csv_data, :update, ocr_strategy: 'handwritten') }

      let(:item) { persist(:item_resource, :ocrable) }

      it 'returns true' do
        expect(ocr_attributes.regenerate_asset_derivatives?).to be true
      end
    end

    context 'when viewing direction has changed' do
      let(:item) { persist(:item_resource, :ocrable) }
      let(:data) { build(:normalized_csv_data, :update, structural: { viewing_direction: 'right-to-left' }) }

      it 'returns true' do
        expect(ocr_attributes.regenerate_asset_derivatives?).to be true
      end
    end
  end

  describe '#to_h' do
    let(:data) { build(:normalized_csv_data, :create, :printed) }

    it 'returns expected hash' do
      expect(ocr_attributes.to_h).to match(ocr_strategy: 'printed', viewing_direction: 'left-to-right',
                                           ocr_language: ['eng'])
    end
  end
end
