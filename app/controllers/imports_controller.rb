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

    @import = current_user.imports.create!(status: "processing", total_files: files.count)

    # Process import synchronously (fast now with S2 geometry batch processing)
    result = TakeoutImportService.new(current_user, @import).call(files)

    if result.completed?
      redirect_to dashboard_path, notice: import_success_message(result)
    else
      redirect_to dashboard_path, alert: "Import failed: #{result.error_messages}"
    end
  rescue StandardError => e
    Rails.logger.error "Import failed: #{e.message}"
    @import&.update(status: "failed", error_messages: e.message)
    redirect_to new_import_path, alert: "Import failed: #{e.message}"
  end

  def show
    @import = current_user.imports.find(params[:id])
  end

  private

  def import_success_message(import)
    places = import.imported_places
    lists = current_user.lists.where("updated_at >= ?", import.created_at).count

    if places > 0
      "Successfully imported #{places} #{'place'.pluralize(places)} into #{lists} #{'list'.pluralize(lists)}!"
    else
      "Import completed, but no new places were found."
    end
  end
end
