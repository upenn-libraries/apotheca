# frozen_string_literal: true

describe CSVImport::Steps::PreserveOptimisticLockToken do
  let(:result) { described_class.new.call(data, item) }
  let(:item) { nil }

  describe '.call' do
    context 'when creating an item and assets' do
      let(:data) { build(:normalized_csv_data, :create) }

      it 'is successful' do
        expect(result).to be_success
      end

      it 'does not add optimistic lock token to data' do
        expect(result.value!).to eq(data)
      end

      it 'does not add optimistic lock token to asset data' do
        expect(result.value![:assets][:arranged].first).not_to include(:optimistic_lock_token)
        expect(result.value![:assets][:arranged].last).not_to include(:optimistic_lock_token)
      end
    end

    context 'when updating an item' do
      let(:data) { build(:normalized_csv_data, :update, assets: { arranged: [{ filename: 'page1' }] }) }
      let(:item) { persist(:item_resource) }

      it 'is successful' do
        expect(result).to be_success
      end

      it 'adds optimistic lock token to item data' do
        expect(result.value!).to include(optimistic_lock_token: item.optimistic_lock_token)
      end

      it 'does not add optimistic lock token to asset data' do
        expect(result.value![:assets][:arranged].first).not_to include(:optimistic_lock_token)
      end
    end

    context 'when updating assets' do
      let(:data) do
        build(:normalized_csv_data, :update, assets: {
                arranged: [{ filename: 'page1' }],
                unarranged: [{ filename: 'page2' }],
                storage: 'sceti_digitized',
                path: ['trade_card/original']
              })
      end
      let(:item) { persist(:item_resource, :with_assets_some_arranged) }

      it 'is successful' do
        expect(result).to be_success
      end

      it 'adds optimistic lock token to item data' do
        expect(result.value!).to include(optimistic_lock_token: item.optimistic_lock_token)
      end

      it 'adds optimistic lock token to asset data' do
        arranged_lock_token = item.presenter.arranged_assets.first.optimistic_lock_token
        unarranged_lock_token = item.presenter.unarranged_assets.first.optimistic_lock_token
        expect(result.value![:assets][:arranged].first).to include(optimistic_lock_token: arranged_lock_token)
        expect(result.value![:assets][:unarranged].first).to include(optimistic_lock_token: unarranged_lock_token)
      end
    end
  end
end
