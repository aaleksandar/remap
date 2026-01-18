class ImportJob < ApplicationJob
  queue_as :default

  def perform(import_id)
    import = Import.find(import_id)
    user = import.user

    # Get attached files and wrap them for the import service
    files = import.files.map { |file| AttachedFileWrapper.new(file) }

    if files.any?
      TakeoutImportService.new(user, import).call(files)
    else
      import.update!(status: "failed", error_messages: "No files found")
    end
  rescue StandardError => e
    Rails.logger.error "ImportJob failed: #{e.message}\n#{e.backtrace.first(5).join("\n")}"
    Import.find_by(id: import_id)&.update!(status: "failed", error_messages: e.message)
  end

  # Wrapper to make Active Storage attachments work like uploaded files
  class AttachedFileWrapper
    attr_reader :original_filename

    def initialize(attachment)
      @attachment = attachment
      @original_filename = attachment.filename.to_s
    end

    def read
      @attachment.download
    end
  end
end
