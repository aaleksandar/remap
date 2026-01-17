class List < ApplicationRecord
  belongs_to :user
  has_many :places, dependent: :destroy

  # Available icons
  ICONS = %w[star flag heart circle bookmark pin].freeze

  # Available colors (Google Maps inspired + extras)
  COLORS = {
    "yellow" => "#FBBC04",
    "green" => "#34A853",
    "red" => "#EA4335",
    "blue" => "#4285F4",
    "purple" => "#9334E6",
    "orange" => "#FF6D01",
    "teal" => "#46BDC6",
    "pink" => "#F538A0"
  }.freeze

  # Default icon/color based on list name
  DEFAULT_ICONS = {
    "Saved Places" => { icon: "star", color: "yellow" },
    "Starred Places" => { icon: "star", color: "yellow" },
    "Want to go" => { icon: "flag", color: "green" },
    "Favorite places" => { icon: "heart", color: "red" },
    "Favorites" => { icon: "heart", color: "red" }
  }.freeze

  validates :name, presence: true
  validates :slug, presence: true, uniqueness: { scope: :user_id }
  validates :icon, inclusion: { in: ICONS }, allow_nil: true
  validates :color, inclusion: { in: COLORS.keys }, allow_nil: true

  before_validation :generate_slug, on: :create
  before_create :set_default_icon_and_color

  scope :visible, -> { where(public: true) }
  scope :by_source, ->(source) { where(source_type: source) }

  def toggle_visibility!
    update!(public: !public?)
  end

  # Get the effective icon (custom or default)
  def effective_icon
    icon.presence || default_config[:icon] || "circle"
  end

  # Get the effective color key (custom or default)
  def effective_color
    color.presence || default_config[:color] || "blue"
  end

  # Get the hex color value
  def color_hex
    COLORS[effective_color] || COLORS["blue"]
  end

  private

  def default_config
    DEFAULT_ICONS[name] || {}
  end

  def set_default_icon_and_color
    config = default_config
    self.icon ||= config[:icon]
    self.color ||= config[:color]
  end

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
