class ImportsController < ApplicationController
  before_action :authenticate_user!

  MAX_FILE_SIZE = 50.megabytes
  MAX_FILES = 100
  ALLOWED_CONTENT_TYPES = %w[application/json text/csv text/plain].freeze
  ALLOWED_EXTENSIONS = %w[.json .csv].freeze

  def new
    @import = current_user.imports.build
  end

  def create
    files = params[:files]&.reject(&:blank?)

    if files.blank?
      redirect_to new_import_path, alert: "Please select files to import."
      return
    end

    # Validate file count
    if files.size > MAX_FILES
      redirect_to new_import_path, alert: "Maximum #{MAX_FILES} files allowed per import."
      return
    end

    # Validate each file
    files.each do |file|
      error = validate_file(file)
      if error
        redirect_to new_import_path, alert: error
        return
      end
    end

    @import = current_user.imports.create!(
      status: "pending",
      total_files: files.count
    )

    # Attach files and queue background job
    @import.files.attach(files)
    ImportJob.perform_later(@import.id)

    redirect_to import_path(@import), notice: "Import started! This page will update automatically."
  rescue StandardError => e
    Rails.logger.error "Import failed: #{e.message}"
    redirect_to new_import_path, alert: "Import failed: #{e.message}"
  end

  def show
    @import = current_user.imports.find(params[:id])
  end

  private

  def validate_file(file)
    filename = file.original_filename
    extension = File.extname(filename).downcase

    # Check file extension
    unless ALLOWED_EXTENSIONS.include?(extension)
      return "Invalid file type: #{filename}. Only JSON and CSV files are allowed."
    end

    # Check file size
    if file.size > MAX_FILE_SIZE
      return "File too large: #{filename}. Maximum size is #{MAX_FILE_SIZE / 1.megabyte}MB."
    end

    # Check content type (basic validation)
    unless ALLOWED_CONTENT_TYPES.include?(file.content_type) || file.content_type&.start_with?("text/")
      return "Invalid content type for: #{filename}."
    end

    nil
  end
end
