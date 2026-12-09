# frozen_string_literal: true

describe WorkingStorage::Path do
  let(:storage) { WorkingStorage.find('sceti_digitized') }
  let(:path)

  context '#valid?'

  describe '#valid?' do
    context 'when the path is valid' do
      it 'returns true' do
        expect(storage.valid_path?('trade_card/original')).to be true
      end
    end

    context 'when path is partial of valid path' do
      it 'returns false' do
        expect(storage.valid_path?('tra')).to be false
      end
    end

    context 'when the path is invalid' do
      it 'returns false' do
        expect(storage.valid_path?('invalid')).to be false
      end
    end

    context 'when the path contains only directories' do
      it 'returns true' do
        expect(storage.valid_path?('trade_card')).to be true
      end
    end

    context 'when the path is a filename' do
      it 'returns true' do
        expect(storage.valid_path?('trade_card/original/front.tif')).to be true
      end
    end
  end

  context '#keys'

  context '#filepaths'

end