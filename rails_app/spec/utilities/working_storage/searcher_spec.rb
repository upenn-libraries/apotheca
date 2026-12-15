# frozen_string_literal: true

describe WorkingStorage::Searcher do
  subject(:searcher) { described_class.new(storage, paths) }

  let(:storage) { WorkingStorage.find('sceti_digitized') }
  let(:paths) { ['trade_card/original', '/'] }

  describe '#find' do
    context 'when file found' do
      it 'returns filepath' do
        expect(searcher.find('front.tif')).to eql 'trade_card/original/front.tif'
      end
    end

    context 'when file not found' do
      it 'returns nil' do
        expect(searcher.find('invalid.tif')).to be_nil
      end
    end

    context 'when duplicate files are present' do
      let(:paths) { ['trade_card/original', 'trade_card/updated'] }

      it 'raises error' do
        expect { searcher.find('front.tif') }.to raise_error(
          WorkingStorage::Searcher::DuplicateFile,
          'Duplicate files found for front.tif at trade_card/original/front.tif and trade_card/updated/front.tif'
        )
      end
    end
  end
end
