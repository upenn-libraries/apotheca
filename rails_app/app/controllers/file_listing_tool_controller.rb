# frozen_string_literal: true

# A tool for listing file on a specified attached drive at a specified path
class FileListingToolController < UIController
  def tool; end

  def file_list
    respond_to do |format|
      if storage && path&.valid?
        if filenames.present?
          format.csv { send_data csv, type: 'text/csv', filename: 'assets.csv', disposition: :download }
          format.json do
            render json: { filenames: filenames.join('; '), drive: params[:drive], path: params[:path] }, status: :ok
          end
        else
          format.csv {}
          format.json { render json: { filenames: nil, drive: params[:drive], path: params[:path] }, status: :ok }
        end
      else
        format.csv {}
        format.json { render json: { error: 'Path invalid!' }, status: :unprocessable_content }
      end
    end
  end

  private

  def csv
    data = filenames.map { |f| { filename: f } }
    StructuredCSV.generate(data)
  end

  def filenames
    path.filenames
  end

  def path
    @path ||= storage&.path(params[:path])
  end

  def storage
    @storage ||= WorkingStorage.find(params[:drive])
  end
end
