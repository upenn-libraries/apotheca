# frozen_string_literal: true

describe CSVImport::Steps::DereferenceThumbnail do
  subject(:result) { described_class.new.call(data, item) }
  let(:item) { persist(:item_resource, :with_assets_all_arranged) }

  context 'when item not provided' do
    let(:data) { build(:normalized_csv_data, :create) }

    it { is_expected.to be_success }

    it 'does not alter data' do
      expect(result.success).to match(data)
    end
  end

  context 'when thumbnail is not provided' do
    let(:data) { build(:normalized_csv_data, :update, uuid: item.id.to_s) }

    it { is_expected.to be_success }

    it 'does not alter data' do
      expect(result.success).to match(data)
    end
  end

  context 'when thumbnail is provided' do
    let(:data) { build(:normalized_csv_data, :update, uuid: item.id.to_s, thumbnail: 'page2') }

    it { is_expected.to be_success }

    it 'removes thumbnail and add thumbnail_asset_id' do
      expect(result.success.key?(:thumbnail)).to be false
      expect(result.success[:thumbnail_asset_id]).to eql item.presenter.arranged_assets.last.id.to_s
    end
  end

  context 'when invalid thumbnail is provided' do
    let(:data) { build(:normalized_csv_data, :update, uuid: item.id.to_s, thumbnail: 'invalid.tif') }

    it 'returns expected error' do
      expect(result).to be_failure
      expect(result.failure).to match(error: :thumbnail_not_found)
    end
  end
end
