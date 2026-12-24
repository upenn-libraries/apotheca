# frozen_string_literal: true

# Factory for CSV Import data . # TODO: improve
#
# This factory is for a non-ActiveModel object. Use `.build` or `.create` to instantiate an object.
FactoryBot.define do
  factory :csv_data, class: 'Hash' do
    imported_by { 'importer@example.com' }
    action { nil }

    trait :invalid do
      action { 'invalid' }
    end

    trait(:with_metadata) do
      metadata do
        {
          collection: [
            { value: 'Arnold and Deanne Kaplan Collection of Early American Judaica (University of Pennsylvania)' }
          ],
          physical_location: [{ value: 'Arc.MS.56' }],
          item_type: [{ value: 'Trade cards' }],
          language: [{ value: 'English' }],
          date: [{ value: '1900-01-01T12:00:00' }],
          name: [{ value: 'J. Rosenblatt & Co.' }],
          geographic_subject: [{ value: 'Baltimore, Maryland, United States' }, { value: 'Maryland, United States' }],
          description: [
            { value: 'J. Rosenblatt & Co.: Importers: Earthenware, China, Majolica, Novelties' },
            { value: '32 South Howard Street, Baltimore, MD' }
          ],
          rights: [{ value: 'No Copyright', uri: 'http://rightsstatements.org/page/NoC-US/1.0/?' }],
          subject: [
            { value: 'House furnishings' }, { value: 'Jewish merchants' }, { value: 'Trade cards (advertising)' }
          ],
          title: [{ value: 'Trade card; J. Rosenblatt & Co.; Baltimore, Maryland, United States; undated;' }]
        }
      end
    end

    factory(:original_csv_data) do
      trait(:create) do
        with_metadata

        action { ImportService::Process::CREATE }
        human_readable_name { 'Trade card; J. Rosenblatt & Co.' }
        structural { { viewing_direction: 'left-to-right', viewing_hint: 'individuals' } }
        assets do
          { arranged_filenames: 'front.tif; back.tif', storage: 'sceti_digitized', path: ['trade_card/original'] }
        end
      end

      trait :update do
        action { ImportService::Process::UPDATE }
      end

      trait :publish do
        publish { 'true' }
      end
    end

    factory(:normalized_csv_data) do
      trait(:create) do
        with_metadata

        action { ImportService::Process::CREATE }
        human_readable_name { 'Trade card; J. Rosenblatt & Co.' }
        structural { { viewing_direction: 'left-to-right', viewing_hint: 'individuals' } }
        assets do
          {
            arranged: [
              { filename: 'front.tif', label: 'Front', transcription: ['Importers'] },
              { filename: 'back.tif',  label: 'Back', annotation: ['mostly blank'] }
            ],
            storage: 'sceti_digitized',
            path: ['trade_card/original']
          }
        end
      end

      trait :update do
        action { ImportService::Process::UPDATE }
        id { persist(:item_resource).id.to_s }
      end

      trait :publish do
        publish { true }
      end

      trait :printed do
        ocr_strategy { 'printed' }
      end
    end

    factory(:preprocessed_csv_data) do
      trait(:create) do
        with_metadata

        action { ImportService::Process::CREATE }
        human_readable_name { 'Trade card; J. Rosenblatt & Co.' }
        structural { { viewing_direction: 'left-to-right', viewing_hint: 'individuals' } }
        assets do
          {
            arranged: [
              { filename: 'front.tif', label: 'Front', path: 'trade_card/original/front.tif',
                transcriptions: [{ mime_type: 'text/plain', contents: 'Importers' }] },
              { filename: 'back.tif', label: 'Back', annotations: [{ text: 'mostly blank' }],
                path: 'trade_card/original/back.tif' }
            ],
            storage: 'sceti_digitized',
            path: ['trade_card/original']
          }
        end
        thumbnail { 'front.tif' }
      end

      trait :publish do
        publish { true }
      end

      trait :update do
        action { ImportService::Process::UPDATE }
        id { persist(:item_resource).id.to_s }
      end

      trait :printed do
        ocr_strategy { 'printed' }
        ocr do
          {
            ocr_strategy: 'printed',
            ocr_language: ['eng'],
            viewing_direction: ['left-to-right']
          }
        end
      end

      trait :regenerate_all_derivatives do
        regenerate_all_derivatives { true }
      end
    end

    skip_create
    initialize_with { attributes }
  end
end
