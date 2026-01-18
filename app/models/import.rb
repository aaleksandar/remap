class Import < ApplicationRecord
  belongs_to :user
  has_many_attached :files

  validates :status, presence: true, inclusion: { in: %w[pending processing completed failed] }

  scope :recent, -> { order(created_at: :desc) }
  scope :active, -> { where(status: %w[pending processing]) }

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
    pending? || processing?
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
end
