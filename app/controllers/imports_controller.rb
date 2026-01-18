class ImportsController < ApplicationController
  before_action :authenticate_user!

  def new
    @import = current_user.imports.build
  end

  def create
    files = params[:files]&.reject(&:blank?)

    if files.blank?
      redirect_to new_import_path, alert: "Please select files to import."
      return
    end

    @import = current_user.imports.create!(
      status: "pending",
      total_files: files.count
    )

    # Attach files and queue background job
    @import.files.attach(files)
    ImportJob.perform_later(@import.id)

    redirect_to dashboard_path, notice: "Import started! You can continue using the app while we process your files."
  rescue StandardError => e
    Rails.logger.error "Import failed: #{e.message}"
    redirect_to new_import_path, alert: "Import failed: #{e.message}"
  end

  def show
    @import = current_user.imports.find(params[:id])
  end
end
