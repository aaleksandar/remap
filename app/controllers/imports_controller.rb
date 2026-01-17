class ImportsController < ApplicationController
  before_action :authenticate_user!

  def new
    @import = current_user.imports.build
  end

  def create
    @import = current_user.imports.create!

    if params[:files].present? && params[:files].reject(&:blank?).any?
      files = params[:files].reject(&:blank?)
      TakeoutImportService.new(current_user, @import).call(files)
      redirect_to import_path(@import), notice: "Import completed successfully!"
    else
      @import.update!(status: "failed", error_messages: "No files selected")
      redirect_to new_import_path, alert: "Please select files to import."
    end
  rescue StandardError => e
    Rails.logger.error "Import failed: #{e.message}"
    redirect_to new_import_path, alert: "Import failed: #{e.message}"
  end

  def show
    @import = current_user.imports.find(params[:id])
  end
end
