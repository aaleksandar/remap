class GeocodePlacesJob < ApplicationJob
  queue_as :default

  def perform(batch_size: 100)
    service = GeocodingService.new

    places = Place.where(latitude: nil)
                  .where.not(google_maps_url: nil)
                  .limit(batch_size)

    geocoded = 0
    failed = 0

    places.find_each do |place|
      if service.geocode_place(place)
        geocoded += 1
      else
        failed += 1
      end

      # Rate limit: Google Places API has 100 QPS limit
      sleep(0.05)
    end

    Rails.logger.info("GeocodePlacesJob: geocoded=#{geocoded}, failed=#{failed}")

    # Schedule next batch if there are more places
    remaining = Place.where(latitude: nil).where.not(google_maps_url: nil).count
    if remaining > 0
      GeocodePlacesJob.set(wait: 1.minute).perform_later(batch_size: batch_size)
    end
  end
end
