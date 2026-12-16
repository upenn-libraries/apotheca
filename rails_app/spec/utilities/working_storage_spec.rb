# frozen_string_literal: true

describe WorkingStorage do
  let(:name) { 'sceti_digitized' }
  let(:storage) { described_class.new(name: name, **Settings.working_storage[name]) }

  describe '.all' do
    it 'returns all configured WorkingStorage instances' do
      expect(described_class.all.length).to be 1
      expect(described_class.all.first).to be_a described_class
    end
  end

  describe '.find' do
    context 'when WorkingStorage is configured' do
      it 'returns WorkingStorage instance' do
        expect(described_class.find(name)).to be_a described_class
      end
    end

    context 'when WorkingStorage is not configured' do
      it 'returns nil' do
        expect(described_class.find('invalid')).to be_nil
      end
    end

    context 'when WorkingStorage has invalid configuration' do
      before { Settings.merge!(working_storage: { new: { bucket: 'something' } }) }
      after  { Settings.reload! }

      it 'returns nil' do
        expect(described_class.find('new')).to be_nil
      end
    end
  end

  describe '#file' do
    context 'when key is valid' do
      let(:file) { storage.file('trade_card/original/front.tif') }

      it 'returns WorkingStorage::File' do
        expect(file).to be_a WorkingStorage::File
        expect(file.original_filename).to eql 'front.tif'
      end
    end

    context 'when key is invalid' do
      it 'returns an error' do
        expect { storage.file('invalid') }.to raise_error(Shrine::FileNotFound)
      end
    end
  end
end
