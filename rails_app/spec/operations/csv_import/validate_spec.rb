# frozen_string_literal: true

describe CSVImport::Validate do
  let(:operation) { described_class.new }

  describe '#call' do
    let(:result) { operation.call(data) }

    shared_examples 'shared_validations' do
      before do
        raise 'action must be set with `let(:action)`' unless defined? action
      end

      context 'when there are no validation errors' do
        let(:data) { build(:normalized_csv_data, action) }

        it 'returns success' do
          expect(result.success?).to be true
        end
      end

      context 'with blank imported_by' do
        let(:data) { build(:normalized_csv_data, action, imported_by: nil) }

        it 'returns failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly('imported_by must be provided')
        end
      end

      context 'when filename missing from assets' do
        let(:data) do
          build(:normalized_csv_data, action).deep_merge(
            assets: { arranged: [{ filename: nil }], unarranged: [{ filename: nil }] }
          )
        end

        it 'return failure' do
          expect(result.failure?).to be true
          expect(
            result.failure[:details]
          ).to contain_exactly('arranged assets missing filename(s)', 'unarranged assets missing filename(s)')
        end
      end

      context 'with invalid metadata fields' do
        let(:data) { build(:normalized_csv_data, action, metadata: { notesX: [{ value: 'important' }] }) }

        it 'return failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly('metadata.notesX[1].value is an invalid field')
        end
      end

      context 'with invalid viewing_hint' do
        let(:data) { build(:normalized_csv_data, action, structural: { viewing_hint: 'invalid' }) }

        it 'return failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly(
            'structural.viewing_hint must be one of: individuals, paged'
          )
        end
      end

      context 'with invalid viewing_direction' do
        let(:data) { build(:normalized_csv_data, action, structural: { viewing_direction: 'invalid' }) }

        it 'return failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly(
            'structural.viewing_direction must be one of: right-to-left, left-to-right, top-to-bottom, bottom-to-top'
          )
        end
      end

      context 'with malformed bibnumber' do
        let(:data) { build(:normalized_csv_data, action, metadata: { bibnumber: [{ value: '123456789' }] }) }

        it 'return failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly('metadata.bibnumber is malformed')
        end
      end

      context 'with invalid storage name' do
        let(:data) do
          build(:normalized_csv_data, action,
                assets: { path: ['invalid'], storage: 'invalid', arranged: [{ filename: 'invalid.tif' }] })
        end

        it 'return failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly('assets.storage must be one of: sceti_digitized')
        end
      end
    end

    context 'when action blank' do
      let(:data) { build(:normalized_csv_data) }

      it 'returns failure' do
        expect(result.failure?).to be true
        expect(result.failure[:details]).to contain_exactly('action must be provided')
      end
    end

    context 'when action is invalid' do
      let(:data) { build(:normalized_csv_data, action: :invalid) }

      it 'returns failure' do
        expect(result.failure?).to be true
        expect(result.failure[:details]).to contain_exactly('action must be one of: create, update')
      end
    end

    context 'when action is create' do
      include_examples 'shared_validations' do
        let(:action) { :create }
      end

      context 'with a unique_identifier already in use' do
        include_context 'with successful requests to lookup EZID'

        let(:data) { build(:normalized_csv_data, :create, unique_identifier: ark) }
        let(:ark) { persist(:item_resource).unique_identifier }

        it 'returns failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly('unique_identifier already assigned to an item')
        end
      end

      context 'with unminted unique_identifier' do
        include_context 'with unsuccessful requests to lookup EZID'

        let(:data) { build(:normalized_csv_data, :create, unique_identifier: 'ark:/99999/fk4invalid') }

        it 'adds error' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly('unique_identifier is not minted')
        end
      end

      context 'with blank human_readable_name' do
        let(:data) { build(:normalized_csv_data, :create, human_readable_name: nil) }

        it 'returns failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly('human_readable_name must be provided')
        end
      end

      context 'with no assets' do
        let(:data) { build(:normalized_csv_data, :create).deep_merge(assets: { arranged: [] }) }

        it 'returns failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly('arranged assets are required')
        end
      end

      context 'with missing required metadata' do
        let(:data) { build(:normalized_csv_data, :create, metadata: {}) }

        it 'returns failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly(
            'metadata missing required fields (bibnumber or title)'
          )
        end
      end

      context 'when thumbnail is not provided in arranged assets' do
        let(:data) { build(:normalized_csv_data, :create, thumbnail: 'invalid.tif') }

        it 'returns failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly('thumbnail does not exist')
        end
      end

      context 'when storage is missing' do
        let(:data) { build(:normalized_csv_data, :create).deep_merge(assets: { storage: nil }) }

        it 'returns failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly('assets.storage is required')
        end
      end

      context 'when path is missing' do
        let(:data) { build(:normalized_csv_data, :create).deep_merge(assets: { path: [] }) }

        it 'returns failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly('assets.path is required')
        end
      end

      context 'when assets nor metadata are provided' do
        let(:data) { build(:normalized_csv_data, :create, thumbnail: 'sample.tif').except(:assets, :metadata) }

        it 'returns failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly(
            'metadata missing required fields (bibnumber or title)',
            'assets.storage is required',
            'assets.path is required',
            'arranged assets are required',
            'thumbnail does not exist'
          )
        end
      end

      context 'when id is provided' do
        let(:data) { build(:normalized_csv_data, :create, id: 'invalid') }

        it 'returns failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly('id is an invalid field')
        end
      end
    end

    context 'when updating item' do
      include_examples 'shared_validations' do
        let(:action) { :update }
      end

      context 'when unique_identifier and id are provided' do
        let(:data) { build(:normalized_csv_data, :update, unique_identifier: 'invalid', id: '12344') }

        it 'returns failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly('id and unique_identifier cannot both be provided')
        end
      end

      context 'when unique_identifier is invalid' do
        let(:data) { build(:normalized_csv_data, :update, id: nil, unique_identifier: 'invalid') }

        it 'returns failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly('unique_identifier is invalid')
        end
      end

      context 'when id is invalid' do
        let(:data) { build(:normalized_csv_data, :update, id: '12345') }

        it 'returns failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly('id is invalid')
        end
      end

      context 'when id and unique_identifier are missing' do
        let(:data) { build(:normalized_csv_data, :update, id: nil, unique_identifier: nil) }

        it 'returns failure' do
          expect(result.failure?).to be true
          expect(result.failure[:details]).to contain_exactly('id or unique_identifier must be provided')
        end
      end
    end
  end
end
