# frozen_string_literal: true

module CSVImport
  class Process < Operation
    operate_on :create, :update

    def call(data)
      case data[:action]
      when 'create'
        create(data)
      when 'update'
        update(data)
      end
    end

    # Run steps for create CSV Import.
    def create(data)
      data = step create_new_assets(data)
      item = step create_item(data)
      item = step publish_item(item) if data[:publish]
      item
    end

    # Run steps for update CSV Import.
    def update(data)
      data = step create_new_assets(data)
      item = step update_item(data)
      data = step update_assets(data)
      item = step regenerate_all_derivatives(data) if data[:regenerate_all_derivatives]
      item = step publish_item(item) if data[:publish]
      item
    end

    # Creates a set of assets.
    #
    # If it fails to create any one asset, it returns the failure and deletes all the assets that
    # were created up to that point.
    #
    # @param data [Hash] csv data
    # @return [Dry::Monad::Success] with csv data including ids for the newly created assets
    def create_new_assets(data)
      created = []
      storage = WorkingStorage.find(data.dig(:assets, :storage))

      %i[arranged unarranged].each do |type|
        next unless data.dig(:assets, type)

        data[:assets][type] = data[:assets][type].map do |asset|
          next asset if asset[:id].present?

          attributes = asset.except(:filename, :path).merge(data.fetch(:ocr, {}))
          attributes[:original_filename] = asset[:filename]
          attributes[:file] = storage.file(asset[:path]) if asset[:path]
          attributes[:created_by] = data[:imported_by]

          case Asset::Create.new(:now).call(**attributes)
          in Success(asset)
            created << asset
            { id: asset.id.to_s, filename: asset.original_filename }
          in Failure(failure)
            delete_assets(created.map(&:id))
            return Failure(error: :error_creating_asset, filename: asset[:filename], exception: failure[:exception],
                           details: Array.wrap(failure[:message]) + failure.fetch(:details, []))
          end
        end
      end

      Success(data)
    end

    # Extracting attributes to create or update an item
    #
    # @param data [Hash]
    def item_attributes(data)
      # Extracting top-level item attributes in a Hash by slicing so we don't unnecessarily set nil values.
      attributes = data.slice(:id, :ocr_strategy, :unique_identifier, :human_readable_name, :internal_notes,
                              :optimistic_lock_token, :thumbnail_asset_id)
      attributes[:updated_by] = data[:imported_by]
      attributes[:descriptive_metadata] = data.fetch(:metadata, {})
      attributes[:structural_metadata] = data.fetch(:structural, {})

      arranged = Array.wrap(data.dig(:assets, :arranged))
      unarranged = Array.wrap(data.dig(:assets, :unarranged))

      if (thumbnail = data[:thumbnail])
        attributes[:thumbnail_asset_id] = arranged.find { |a| a[:filename] == thumbnail }&.fetch(:id)
      end

      attributes[:structural_metadata][:arranged_asset_ids] = arranged.pluck(:id) if arranged.present?
      attributes[:asset_ids] = arranged.pluck(:id) + unarranged.pluck(:id) if arranged.present? || unarranged.present?

      attributes
    end

    def create_item(data)
      attributes = item_attributes(data)
      attributes[:created_by] = data[:created_by] || data[:imported_by]

      result = Item::Create.call(attributes)

      delete_assets(attributes[:asset_ids]) if result.failure?

      result
    end

    def publish_item(item)
      Item::Publish.call(item.id.to_s, item.updated_by).or do |failure|
        Failure(
          error: :publishing_error,
          details: Array.wrap(failure[:message]),
          exception: failure[:exception]
        )
      end
    end

    def update_item(data)
      attributes = item_attributes(data)

      case Item::Update.call(**attributes)
      in Success[item]
        Success(item)
      in Failure[failure]
        # TODO: delete_assets(created_assets) # how are we going to get newly created assets
        Failure(**failure)
      end
    end

    # Updating assets.
    #
    # This step assumes that pre-processing steps were complete to remove unchanged attributes (including removing
    # the path if the file is unnchanged).
    def update_assets(data)
      storage = WorkingStorage.find(data.dig(:assets, :storage))

      errors = []

      %i[arranged unarranged].each do |type|
        Array.wrap(data.dig(:assets, type)).each do |asset|
          next if asset.slice(:label, :path, :annotations, :transcriptions).empty?

          update_attributes = asset.except(:filename, :path)

          update_attributes[:updated_by] = data[:imported_by]

          if asset[:path]
            update_attributes[:file] = storage.file(asset[:path])
            update_attributes.merge!(data.fetch(:ocr, {}))
          end

          result = Asset::Update.new(:now).call(**update_attributes)

          errors << "Error occurred updating #{asset[:filename]}: #{result.failure[:message]}" if result.failure?
        end
      end

      if errors.present?
        Failure(error: :failure_updating_assets, details: errors)
      else
        Success(data)
      end
    end

    # Deletes all the assets given.
    #
    # @param asset_ids [<Array<String>]
    def delete_assets(asset_ids)
      asset_ids.each { |id| Asset::Purge.call(id) }

      Success(asset_ids)
    end

    def regenerate_all_derivatives(data)
      Item::RegenerateAllDerivatives.call(id: data[:id], updated_by: data[:imported_by], republish: false)
    end
  end
end
