# frozen_string_literal: true

module CSVImport
  class Process < Operation
    def call(data)
      if data[:action] == 'create'
        create(data)
      elsif data[:action] == 'update'
        update(data)
      end
    end

    def create(data)
      data = create_new_assets(data)
      item = create_item(data)
      # TODO: publish item if requested
      # TODO: need to convert thumbnail filename to thumbnail id
    end

    def update(data)
      data = create_new_assets(data)
      data = update_item(data)
      update_assets(data)
      # TODO: need to convert thumbnail filename to thumbnail id
      # TODO: regenerate derivatives if needed
      # TODO: publish item if needed
    end

    # TODO: this is assuming we can create assets without having to update them later to add the file.
    # Creates a set of assets. If it fails to create any one asset, it returns the failure
    # and deletes all the assets that were created up to that point.
    #
    # @param data [Hash] csv data
    # @return [Hash] csv data including ids for the newly created assets # TODO: but really this returns a monad?
    def create_new_assets(data)
      created = []

      [:arranged, :unarranged].each do |type|
        data[:assets][type] = data[:assets][type].map do |asset|
          next asset unless asset[:id].blank?

          case create_asset(asset)
          in Success[asset]
            created << asset
            { id: asset.id }
          in Failure[error:, exception:]
            # TODO: have to delete previously created assets
            return Failure(error:, exception: exception) # TODO: forward this error as is or add more information
          end
        end
      end

      Success(data)
    end

    def create_item(data)
      #TODO
    end

    def update_item(data)
      #TODO
    end

    # TODO: assumes that while preprocessing we:
    #   1. remove any attributes that are unchanged
    #   2. we check to see if any files have the same checksum as the file currently loaded
    def update_assets(data)
      assets[:assets][:arranged].map do |asset|
        update_attributes = assets.except(:id)
        # if asset needs to be updated (check to see if any new metadata or files are present)
        if update_attributes.present?
          Asset::Update.call(update_attributes)
        end
      end
    end
  end
end