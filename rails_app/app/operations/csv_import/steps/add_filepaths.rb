# frozen_string_literal: true

module CSVImport
  module Steps
    # TODO:
    class AddFilepaths
      include Dry::Monads[:result]

      # Find each file in storage if storage data is provided. Adds filepath information to data hash if file is found in storage.
      def call(data)
        searcher = create_searcher(data)

        return Success(data) if searcher.nil?

        [:arranged, :unarranged].each do |key|
          data[:assets][key].each do |asset|
            next unless asset[:filename]

            asset[:path] = searcher.find(asset[:filename])
          end
        end

        Success(data)
      rescue WorkingStorage::Searcher::DuplicateFile => e
        Failure(error: :duplicate_files_found, exception: e) # TODO: error message from exception contains filepath information
      rescue StandardError => e
        Failure(error: :error_locating_file, exception: e)
      end

      def create_searcher(data)
        storage = WorkingStorage.find(data.dig(:assets, :storage))
        paths = Array.wrap(data.dig(:assets, :path))

        return if storage.nil? || paths.blank?

        storage.searcher(paths)
      end
    end
  end
end
