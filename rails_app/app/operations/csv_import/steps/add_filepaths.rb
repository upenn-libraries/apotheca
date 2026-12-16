# frozen_string_literal: true

module CSVImport
  module Steps
    # Adds filepath information to data hash if file is found in storage.
    class AddFilepaths
      include Dry::Monads[:result]

      # For each file found in storage, add the complete path to the file to the asset data.
      def call(data)
        searcher = create_searcher(data)

        return Success(data) if searcher.nil?

        [:arranged, :unarranged].each do |key|
          Array.wrap(data.dig(:assets, key)).each do |asset|
            next unless asset[:filename]

            asset[:path] = searcher.find(asset[:filename])
          end
        end

        Success(data)
      rescue WorkingStorage::Searcher::DuplicateFile => e
        Failure(error: :duplicate_files_found, exception: e)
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
