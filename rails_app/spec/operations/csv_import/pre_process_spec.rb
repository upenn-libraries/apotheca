# frozen_string_literal: true

describe CSVImport::PreProcess do
  let(:operation) { described_class.new }

  describe '#call' do
    subject(:result) { operation.call(data) }

    context 'when creating' do
      let(:data) { build(:normalized_csv_data, :create, :printed) }

      it { is_expected.to be_success }

      it 'adds ocr attributes' do
        expect(result.value!).to include(ocr: { ocr_language: ['eng'], ocr_strategy: 'printed',
                                                viewing_direction: 'left-to-right' })
      end

      it 'preprocesses the asset data' do
        expect(result.value!).to include(
          assets: {
            arranged: [
              { filename: 'front.tif', label: 'Front', transcriptions:
                [{ mime_type: 'text/plain', contents: 'Importers' }],
                path: 'trade_card/original/front.tif' },
              { filename: 'back.tif', label: 'Back', annotations: [{ text: 'mostly blank' }],
                path: 'trade_card/original/back.tif' }
            ],
            storage: 'sceti_digitized',
            path: ['trade_card/original']
          }
        )
      end
    end

    context 'when updating' do
      let(:item) { persist(:item_resource, :with_full_asset) }
      let(:data) do
        build(:normalized_csv_data, :update, unique_identifier: item.unique_identifier, id: nil,
                                             assets: {
                                               arranged: [{ filename: 'front.tif', label: 'Updated label',
                                                            annotation: ['Front of Card'] }],
                                               unarranged: [{ filename: 'back.tif',
                                                              transcription: ['Some transcription'] }],
                                               storage: 'sceti_digitized',
                                               path: ['trade_card/original']
                                             })
      end

      it { is_expected.to be_success }

      it 'preserves item\'s optimistic lock token' do
        expect(result.value!).to include(optimistic_lock_token: item.optimistic_lock_token)
      end

      it 'adds item id to attributes' do
        expect(result.value!).to include(id: item.id.to_s)
      end

      it 'removes unique identifier from attributes' do
        expect(result.value!).not_to include(:unique_identifier)
      end

      it 'preprocesses the asset data' do
        lock_token = item.presenter.assets.first.optimistic_lock_token
        expect(result.value!.dig(:assets, :arranged).first).to eq(id: item.presenter.assets.first.id.to_s,
                                                                  filename: 'front.tif',
                                                                  label: 'Updated label',
                                                                  optimistic_lock_token: lock_token)
        expect(result.value!.dig(:assets, :unarranged).first).to eq(filename: 'back.tif',
                                                                    path: 'trade_card/original/back.tif',
                                                                    transcriptions: [
                                                                      { mime_type: 'text/plain',
                                                                        contents: 'Some transcription' }
                                                                    ])
      end

      context 'with no change in OCR attributes' do
        it 'does not flag asset derivatives for regeneration' do
          expect(result.value!).not_to include(:regenerate_asset_derivatives)
        end
      end

      context 'with change in OCR attributes' do
        let(:item) { persist(:item_resource, :ocrable) }
        let(:data) { build(:normalized_csv_data, :update, id: item.id, ocr_strategy: 'handwritten') }

        it 'flags asset derivatives for regeneration' do
          expect(result).to be_success
          expect(result.value!).to include(regenerate_asset_derivatives: true)
        end
      end
    end

    context 'when a preprocessing step fails' do
      let(:data) do
        build(:normalized_csv_data, :update, assets: { arranged: [{ filename: 'front.tif', label: 'New label' }],
                                                       storage: 'invalid', path: 'trade_card/original' })
      end

      it 'returns the failure' do
        expect(result).to be_failure
        expect(result.failure).to match(error: :file_not_found,
                                        filenames: 'front.tif',
                                        message: 'Files in storage missing for front.tif.')
      end
    end
  end
end
