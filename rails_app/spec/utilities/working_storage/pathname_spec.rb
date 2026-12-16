# frozen_string_literal: true

describe WorkingStorage::Pathname do
  subject(:pathname) { described_class.new(storage, path) }

  let(:storage) { WorkingStorage.find('sceti_digitized') }
  let(:path) { 'trade_card/original' }

  describe '#valid?' do
    context 'when the path is valid' do
      it { is_expected.to be_valid }
    end

    context 'when path is partial of valid path' do
      let(:path) { 'tra' }

      it { is_expected.not_to be_valid }
    end

    context 'when the path is invalid' do
      let(:path) { 'invalid' }

      it { is_expected.not_to be_valid }
    end

    context 'when the path contains only directories' do
      let(:path) { 'trade_card' }

      it { is_expected.to be_valid }
    end

    context 'when the path is a filename' do
      let(:path) { 'trade_card/original/front.tif' }

      it { is_expected.to be_valid }
    end
  end

  describe '#filepaths' do
    context 'when path invalid' do
      let(:path) { 'not_valid' }

      it 'returns empty array' do
        expect(pathname.filepaths).to be_empty
      end
    end

    context 'when path contains only directories' do
      let(:path) { 'trade_card' }

      it 'returns empty array' do
        expect(pathname.filepaths).to be_empty
      end
    end

    context 'when path contains files' do
      let(:path) { '' }

      it 'returns expected filepaths (ignoring nested files)' do
        expect(pathname.filepaths).to contain_exactly('bell.wav', 'dummy.pdf', 'video.mov')
      end

      it 'ignores any dotfiles' do
        expect(pathname.filepaths).not_to include('.example-dotfile')
      end
    end

    context 'when path is a subdirectory' do
      it 'returns all files in subdirectory' do
        expect(pathname.filepaths).to contain_exactly('trade_card/original/front.tif', 'trade_card/original/back.tif')
      end
    end

    context 'when path is partial valid path' do
      let(:path) { 'tra' }

      it 'return empty array' do
        expect(pathname.filepaths).to be_empty
      end
    end

    context 'when path contains a filename' do
      let(:path) { 'trade_card/original/front.tif' }

      it 'returns the filename' do
        expect(pathname.filepaths).to contain_exactly('trade_card/original/front.tif')
      end
    end
  end

  describe '#filenames' do
    it 'returns expected filenames' do
      expect(pathname.filenames).to contain_exactly('front.tif', 'back.tif')
    end
  end

  describe '#normalized_path' do
    context 'when directory path does not end with a slash' do
      let(:path) { '/test' }

      it 'returns path with slash at the end' do
        expect(pathname.normalized_path).to eq('test/')
      end
    end

    context 'when filepath' do
      let(:path) { '/test.jpg' }

      it 'does not modify end of path' do
        expect(pathname.normalized_path).to eq('test.jpg')
      end
    end
  end
end
