# frozen_string_literal: true

describe CSVImport::Process do
  let(:operation) { described_class.new }

  describe '#call'

  describe '#create' do
    subject(:result) { operation.create(data) }

    include_context 'with successful requests to mint EZID'
    include_context 'with successful requests to update EZID'

    let(:item) { result.success }
    let(:arranged_assets) { item.presenter.arranged_assets }

    context 'when creating an item' do
      let(:data) { build(:preprocessed_csv_data, :create, thumbnail: 'back.tif') }

      it 'is successful' do
        expect(result).to be_success
        expect(item).to be_a ItemResource
      end

      it 'creates expected Item' do
        expect(item).to have_attributes(human_readable_name: 'Trade card; J. Rosenblatt & Co.')
        expect(
          item.descriptive_metadata.collection.first.value
        ).to eql 'Arnold and Deanne Kaplan Collection of Early American Judaica (University of Pennsylvania)'
      end

      it 'has expected number of Assets' do
        expect(item.asset_ids.length).to be 2
        expect(arranged_assets.length).to be 2
      end

      it 'creates assets with expected metadata' do
        expect(arranged_assets[0]).to have_attributes(
          original_filename: 'front.tif',
          label: 'Front',
          transcriptions: an_array_matching(an_object_having_attributes(contents: 'Importers'))
        )
        expect(arranged_assets[1]).to have_attributes(
          original_filename: 'back.tif',
          label: 'Back',
          annotations: an_array_matching(an_object_having_attributes(text: 'mostly blank'))
        )
      end

      it 'generates non-ocr derivatives' do
        expect(arranged_assets[0].derivatives.map(&:type)).to contain_exactly('iiif_image', 'thumbnail')
        expect(arranged_assets[1].derivatives.map(&:type)).to contain_exactly('iiif_image', 'thumbnail')
      end

      it 'sets thumbnail' do
        expect(item.thumbnail_asset_id).to eq item.structural_metadata.arranged_asset_ids.last
      end
    end

    context 'when creating an item and publishing' do
      include_context 'with successful publish request'

      let(:data) { build(:preprocessed_csv_data, :create, :publish) }

      it { is_expected.to be_success }

      it 'makes publishing request' do
        result
        expect(
          a_request(:post, publishing_endpoint.webhook_url).with(body: hash_including(event: 'publish'))
        ).to have_been_made
      end

      it 'sets publishing values' do
        expect(item).to have_attributes(
          published: true, first_published_at: be_a(DateTime), last_published_at: be_a(DateTime)
        )
      end
    end

    context 'when creating an item and publishing fails' do
      include_context 'with unsuccessful publish request'

      let(:data) { build(:preprocessed_csv_data, :create, :publish) }

      it { is_expected.to be_failure }

      it 'returns expected error' do
        expect(result.failure).to include(
          error: :publishing_error,
          message: 'Item was successfully created/updated. Please retry publishing.',
          details: ['Request to publishing endpoint failed: Crazy Solr error']
        )
      end
    end

    context 'when creating an item with a metadata error' do
      let(:data) { build(:preprocessed_csv_data, :create, metadata: { subjects: [{ value: 'Trade Cards' }] }) }

      it { is_expected.to be_failure }

      it 'returns expected failure object' do
        expect(result.failure).to include(error: :validation_failed, details: ["Title can't be blank"])
      end

      it 'does not leave orphaned assets or items' do
        result
        expect(Query.postgres.find_all.count).to be 0
      end

      it 'removes all ResourceEvents' do
        result
        expect(ResourceEvent.all.count).to be 0
      end
    end

    context 'when creating an item with an asset error' do
      # Mock a miscellaneous error arising from file characterization.
      before do
        fits = instance_double(FileCharacterization::Fits)
        allow(FileCharacterization::Fits).to receive(:new) { fits }
        allow(fits).to receive(:examine).and_raise(FileCharacterization::Fits::Error, 'Unexpected Error')
      end

      let(:data) { build(:preprocessed_csv_data, :create) }

      it { is_expected.to be_failure }

      it 'return expected failure object' do
        expect(result.failure).to include(
          error: :error_creating_asset,
          message: 'Error while creating an asset for front.tif.',
          details: ['Error while running file characterization: Unexpected Error'],
          exception: be_a(FileCharacterization::Fits::Error)
        )
      end

      it 'does not leave orphaned assets or items' do
        result
        expect(Query.postgres.find_all.count).to be 0
      end

      it 'removes all ResourceEvents' do
        result
        expect(ResourceEvent.all.count).to be 0
      end
    end

    context 'when creating an item with a pre-minted ark' do
      include_context 'with successful requests to lookup EZID'

      let(:data) { build(:preprocessed_csv_data, :create, unique_identifier: 'ark:/99999/test') }

      it { is_expected.to be_success }

      it 'preserves the pre-minted ark' do
        expect(item.unique_identifier).to eq('ark:/99999/test')
      end
    end

    context 'when creating an item with a printed ocr_strategy' do
      let(:data) { build(:preprocessed_csv_data, :create, :printed) }

      it { is_expected.to be_success }

      it 'adds ocr_strategy' do
        expect(item).to have_attributes(ocr_strategy: 'printed')
      end

      it 'generates OCR derivatives' do
        expect(arranged_assets[0].derivatives.map(&:type)).to contain_exactly(
          'thumbnail', 'iiif_image', 'text', 'textonly_pdf', 'hocr'
        )
        expect(arranged_assets[1].derivatives.map(&:type)).to contain_exactly('thumbnail', 'iiif_image')
      end
    end
  end

  describe '#update' do
    subject(:result) { operation.update(data) }

    include_context 'with successful requests to update EZID'

    let(:item) { persist(:item_resource, :with_faker_metadata, :with_full_asset) }
    let(:updated_item) { result.value! }

    context 'when updating an item\'s descriptive metadata' do
      include_context 'with successful publish request'

      let(:data) do
        build(
          :preprocessed_csv_data, :update, :publish,
          id: item.id.to_s,
          structural: { viewing_direction: 'left-to-right' },
          metadata: {
            collection: [{ value: 'Very important new collection' }],
            physical_format: [{ value: 'New' }],
            language: []
          }
        )
      end

      it { is_expected.to be_success }

      it 'updates expected descriptive metadata' do
        expect(
          updated_item.descriptive_metadata.collection.pluck(:value)
        ).to contain_exactly('Very important new collection')
        expect(updated_item.descriptive_metadata.physical_format.pluck(:value)).to contain_exactly('New')
      end

      it 'does not update title' do
        expect(updated_item.descriptive_metadata.title).to match_array(item.descriptive_metadata.title)
      end

      it 'does not update internal notes' do
        expect(updated_item.internal_notes).to match_array(item.internal_notes)
      end

      it 'updates expected structural metadata' do
        expect(updated_item.structural_metadata.viewing_direction).to eql 'left-to-right'
        expect(updated_item.structural_metadata.viewing_hint).to eql item.structural_metadata.viewing_hint
      end

      it 'removes language' do
        expect(updated_item.descriptive_metadata.language).to be_blank
      end

      it 'does not regenerates all asset derivatives' do
        regenerate_all_derivatives = Item::RegenerateAllDerivatives.new
        allow(Item::RegenerateAllDerivatives).to receive(:new).and_return(regenerate_all_derivatives)
        allow(regenerate_all_derivatives).to receive(:call).with(any_args).and_call_original
        result
        expect(regenerate_all_derivatives).not_to have_received(:call).with(id: updated_item.id.to_s,
                                                                            updated_by: 'importer@example.com')
      end

      it 'publishes item' do
        expect(updated_item).to have_attributes(
          published: true, first_published_at: be_a(DateTime), last_published_at: be_a(DateTime)
        )
      end
    end

    context 'when updating existing assets and adding new assets' do
      let(:item) { persist(:item_resource, :with_faker_metadata, :with_full_assets_some_arranged) }

      let(:data) do
        build(
          :preprocessed_csv_data, :update,
          id: item.id.to_s,
          thumbnail: 'back.tif',
          assets: {
            arranged: [
              { id: item.presenter.arranged_assets.first.id.to_s, filename: 'front.tif',
                transcriptions: [{ mime_type: 'text/plain', contents: 'New transcription' }],
                path: 'trade_card/updated/front.tif' },
              { id: item.presenter.unarranged_assets.first.id.to_s, filename: 'back.tif',
                annotations: [{ text: 'mostly blank' }] }
            ],
            unarranged: [{ filename: 'dummy.pdf', path: 'dummy.pdf' }],
            storage: 'sceti_digitized',
            path: ['trade_card/updated']
          }
        )
      end

      it { is_expected.to be_success }

      it 'correctly attaches and arranges assets' do
        expect(updated_item.presenter.arranged_assets.map(&:original_filename)).to eql ['front.tif', 'back.tif']
        expect(updated_item.presenter.unarranged_assets.map(&:original_filename)).to eql ['dummy.pdf']
      end

      it 'updates asset metadata' do
        asset = updated_item.presenter.arranged_assets.first
        expect(asset.transcriptions.map(&:contents)).to contain_exactly('New transcription')
      end

      it 'update preservation file' do
        front = updated_item.presenter.arranged_assets.first
        expect(
          front.technical_metadata.sha256
        ).to eql 'e8b02e24ff4223af1f4c8a351b7dc8e4b226e4b13c7b3b3e68be827a071e120f'
      end

      it 'creates new asset' do
        asset = updated_item.presenter.unarranged_assets.first
        expect(asset).to have_attributes(
          label: be_nil,
          original_filename: 'dummy.pdf',
          preservation_file_id: be_a(Valkyrie::ID)
        )
      end

      it 'does not generate OCR derivatives' do
        expect(
          updated_item.presenter.arranged_assets.first.derivatives.map(&:type)
        ).to contain_exactly('iiif_image', 'thumbnail')
      end

      it 'updates the thumbnail' do
        expect(updated_item.presenter.thumbnail).to have_attributes(original_filename: 'back.tif')
      end
    end

    context 'when updating existing assets and there\'s an error' do
      let(:data) do
        build(
          :preprocessed_csv_data, :update,
          unique_identifier: item.unique_identifier,
          assets: {
            storage: 'sceti_digitized',
            arranged: [
              { id: item.presenter.assets.first.id.to_s, filename: 'front.tif', path: '.example-dotfile',
                label: 'Front', annotations: [{ text: 'Business advertisement' }] }
            ]
          }
        )
      end

      it { is_expected.to be_failure }

      it 'return expected error' do
        expect(result.failure).to include(
          error: :failure_updating_assets,
          message: 'All changes were applied except the updates to some asset(s). These issues must be fixed manually.',
          details: ['Error occurred updating front.tif: File has an invalid extension.']
        )
      end
    end

    context 'when setting ocr_strategy to print and updating preservation file' do
      let(:data) do
        build(
          :preprocessed_csv_data, :update, :printed, :regenerate_all_derivatives,
          assets: {
            arranged: [
              { id: item.presenter.assets.first.id.to_s, filename: 'front.tif',
                path: 'trade_card/updated/front.tif' }
            ],
            storage: 'sceti_digitized'
          },
          id: item.id.to_s
        )
      end

      it { is_expected.to be_success }

      it 'sets ocr_strategy' do
        expect(updated_item).to have_attributes(ocr_strategy: 'printed')
      end

      it 'generates ocr derivatives' do
        expect(updated_item.presenter.assets.first.derivatives.map(&:type)).to include('textonly_pdf', 'hocr', 'text')
      end

      it 'regenerates all asset derivatives' do
        regenerate_all_derivatives = Item::RegenerateAllDerivatives.new
        allow(Item::RegenerateAllDerivatives).to receive(:new).and_return(regenerate_all_derivatives)
        allow(regenerate_all_derivatives).to receive(:call).with(any_args).and_call_original
        result
        expect(regenerate_all_derivatives).to have_received(:call).with(id: updated_item.id.to_s,
                                                                        updated_by: 'importer@example.com',
                                                                        republish: false)
      end
    end

    context 'when updating an item with additional asset and there\'s an error' do
      # Returning a virus check failure when updating the newly created asset.
      before do
        step_double = instance_double(Asset::Steps::VirusCheck)
        allow(Asset::Steps::VirusCheck).to receive(:new).and_return(step_double)
        allow(step_double).to receive(:call).with(instance_of(AssetChangeSet), duck_type(:read)) do
          Dry::Monads::Failure.new(error: :virus_detected)
        end
      end

      let(:data) do
        build(
          :preprocessed_csv_data, :update,
          assets: {
            arranged: [
              { id: item.presenter.assets.first.id.to_s, filename: 'front.tif' },
              { filename: 'back.tif', label: 'Back', annotation: ['mostly blank'],
                path: 'trade_card/original/back.tif' }
            ],
            storage: 'sceti_digitized',
            path: 'trade_card/original/back.tif'
          },
          id: item.id.to_s
        )
      end

      it { is_expected.to be_failure }

      it 'removes newly created asset' do
        result
        expect(
          Valkyrie::MetadataAdapter.find(:postgres).query_service.find_all_of_model(model: AssetResource).count
        ).to be 1
      end

      it 'does not record any events' do
        result
        expect(ResourceEvent.count).to be 0
      end
    end
  end
end
