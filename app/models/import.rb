class Import < ApplicationRecord
  belongs_to :user
  has_many_attached :files

  # Broadcast updates via Turbo Streams for real-time progress
  after_update_commit :broadcast_progress

  validates :status, presence: true, inclusion: { in: %w[pending processing completed failed] }

  STALE_THRESHOLD = 1.hour

  scope :recent, -> { order(created_at: :desc) }
  scope :active, -> { where(status: %w[pending processing]).where("updated_at > ?", STALE_THRESHOLD.ago) }

  def pending?
    status == "pending"
  end

  def processing?
    status == "processing"
  end

  def completed?
    status == "completed"
  end

  def failed?
    status == "failed"
  end

  def active?
    (pending? || processing?) && updated_at > STALE_THRESHOLD.ago
  end

  def progress_percentage
    return 0 if total_rows.zero?
    [(processed_rows.to_f / total_rows * 100).round, 100].min
  end

  # Update progress efficiently (batch updates to reduce DB writes)
  def update_progress(rows_processed, batch_size: 50)
    self.processed_rows = rows_processed
    save!(touch: false) if rows_processed % batch_size == 0 || rows_processed == total_rows
  end

  private

  def broadcast_progress
    # Only update header when status actually changes (prevents spinner animation reset)
    if saved_change_to_status?
      broadcast_replace_to(
        "import_#{id}",
        target: "import_status_header",
        partial: "imports/status_header",
        locals: { import: self }
      )
    end

    # Always update progress section
    broadcast_replace_to(
      "import_#{id}",
      target: "import_status_progress",
      partial: "imports/status_progress",
      locals: { import: self }
    )

    # Remove from dashboard active imports when no longer active
    unless active?
      broadcast_remove_to(
        "import_#{id}",
        target: "dashboard_import_#{id}"
      )
    end
  end
end
