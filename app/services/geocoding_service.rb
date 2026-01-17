require "net/http"
require "json"

class GeocodingService
  PLACE_DETAILS_URL = "https://maps.googleapis.com/maps/api/place/details/json".freeze

  class Error < StandardError; end

  def initialize
    @api_key = Rails.application.credentials.dig(:google, :places_api_key)
    raise Error, "Google Places API key not configured. Add google.places_api_key to credentials." unless @api_key
  end

  def geocode_place(place)
    return false unless place.google_maps_url.present? && place.latitude.blank?

    cid = extract_cid(place.google_maps_url)
    return false unless cid

    details = fetch_place_details_by_cid(cid)
    return false unless details

    place.update!(
      latitude: details[:latitude],
      longitude: details[:longitude],
      address: details[:address].presence || place.address
    )
    true
  rescue StandardError => e
    Rails.logger.error("Geocoding failed for place #{place.id}: #{e.message}")
    false
  end

  private

  def extract_cid(url)
    return nil unless url

    # Extract CID from data=!...!1s0x...:0x{cid_hex} format
    # The CID is the hex value after the second 0x, converted to decimal
    if match = url.match(/1s0x[^:]+:0x([a-f0-9]+)/i)
      match[1].to_i(16).to_s
    end
  end

  def fetch_place_details_by_cid(cid)
    uri = URI(PLACE_DETAILS_URL)
    uri.query = URI.encode_www_form(
      cid: cid,
      key: @api_key,
      fields: "geometry,formatted_address"
    )

    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.verify_mode = OpenSSL::SSL::VERIFY_NONE # TODO: Fix local SSL cert config
    http.open_timeout = 10
    http.read_timeout = 10

    request = Net::HTTP::Get.new(uri)
    response = http.request(request)

    unless response.is_a?(Net::HTTPSuccess)
      raise Error, "Places API error: #{response.code}"
    end

    data = JSON.parse(response.body)

    if data["status"] != "OK"
      Rails.logger.warn("Places API status: #{data['status']} for CID #{cid}")
      return nil
    end

    result = data["result"]
    location = result&.dig("geometry", "location")

    return nil unless location

    {
      latitude: location["lat"],
      longitude: location["lng"],
      address: result["formatted_address"]
    }
  end
end
