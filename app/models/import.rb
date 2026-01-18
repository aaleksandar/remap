class Import < ApplicationRecord
  belongs_to :user
  has_many_attached :files

  validates :status, presence: true, inclusion: { in: %w[pending processing completed failed] }

  scope :recent, -> { order(created_at: :desc) }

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

  def progress_percentage
    return 0 if total_files.zero?
    (processed_files.to_f / total_files * 100).round
  end
end
