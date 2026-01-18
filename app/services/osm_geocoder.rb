# Geocode places using OpenStreetMap Nominatim API
# Uses approximate coordinates (from S2) as a search hint to find accurate locations
#
# Nominatim usage policy: max 1 request/second, must include User-Agent
# https://operations.osmfoundation.org/policies/nominatim/

class OsmGeocoder
  NOMINATIM_URL = "https://nominatim.openstreetmap.org/search".freeze
  USER_AGENT = "Remap/1.0 (https://remap.live)".freeze

  # Search radius in degrees (roughly 10km)
  SEARCH_RADIUS = 0.1

  class << self
    # Find coordinates for a place using its name and approximate location
    # Returns [latitude, longitude] or nil if not found
    def geocode(name, approx_lat:, approx_lng:)
      return nil if name.blank?

      # Try bounded search first, then unbounded if no results
      coords = search_nominatim(name, approx_lat, approx_lng, bounded: true)
      coords ||= search_nominatim(name, approx_lat, approx_lng, bounded: false)
      coords
    end

    private

    def search_nominatim(name, approx_lat, approx_lng, bounded:)
      # Create a bounding box around the approximate location
      viewbox = [
        approx_lng - SEARCH_RADIUS,
        approx_lat - SEARCH_RADIUS,
        approx_lng + SEARCH_RADIUS,
        approx_lat + SEARCH_RADIUS
      ].join(",")

      params = {
        q: name,
        format: "json",
        viewbox: viewbox,
        bounded: bounded ? 1 : 0,
        limit: 1,
        addressdetails: 0
      }

      uri = URI(NOMINATIM_URL)
      uri.query = URI.encode_www_form(params)

      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = true
      http.verify_mode = OpenSSL::SSL::VERIFY_PEER
      http.open_timeout = 10
      http.read_timeout = 10

      request = Net::HTTP::Get.new(uri)
      request["User-Agent"] = USER_AGENT

      response = http.request(request)
      return nil unless response.is_a?(Net::HTTPSuccess)

      results = JSON.parse(response.body)
      return nil if results.empty?

      best = results.first
      lat = best["lat"].to_f
      lng = best["lon"].to_f

      # Sanity check: result should be within ~50km of approximate location
      distance = Math.sqrt((lat - approx_lat)**2 + (lng - approx_lng)**2)
      return nil if distance > 0.5  # ~50km

      [lat, lng]
    rescue StandardError => e
      Rails.logger.warn("OSM geocoding failed for '#{name}': #{e.message}")
      nil
    end

    public

    # Batch geocode places with rate limiting (1 req/sec)
    # Yields progress: { place:, coords:, index:, total: }
    def batch_geocode(places, &block)
      results = {}

      places.each_with_index do |place, index|
        next unless place.latitude && place.longitude

        coords = geocode(
          place.title,
          approx_lat: place.latitude,
          approx_lng: place.longitude
        )

        results[place.id] = coords

        yield(place: place, coords: coords, index: index, total: places.size) if block_given?

        # Rate limit: 1 request per second (Nominatim policy)
        sleep(1.1) if index < places.size - 1
      end

      results
    end
  end
end
