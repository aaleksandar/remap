class List < ApplicationRecord
  belongs_to :user
  has_many :places, dependent: :destroy

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: { scope: :user_id }

  before_validation :generate_slug, on: :create

  scope :visible, -> { where(public: true) }
  scope :by_source, ->(source) { where(source_type: source) }

  def toggle_visibility!
    update!(public: !public?)
  end

  private

  def generate_slug
    return if slug.present?
    base_slug = name.to_s.parameterize
    base_slug = "list" if base_slug.blank?
    self.slug = base_slug
    counter = 1
    while user&.lists&.where(slug: slug)&.where&.not(id: id)&.exists?
      self.slug = "#{base_slug}-#{counter}"
      counter += 1
    end
  end
end
