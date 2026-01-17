class Place < ApplicationRecord
  belongs_to :list, counter_cache: :places_count

  validates :title, presence: true

  def coordinates?
    latitude.present? && longitude.present?
  end

  def google_maps_link
    if coordinates?
      "https://www.google.com/maps/search/?api=1&query=#{latitude},#{longitude}"
    elsif google_maps_url.present?
      google_maps_url
    end
  end
end
