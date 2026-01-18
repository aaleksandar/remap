# S2 Geometry decoder - extracts lat/lng from Google Maps S2 Cell IDs
# Uses the Python s2cell library for accurate decoding
# This allows us to decode coordinates from Google Maps URLs WITHOUT any API calls - completely free!
#
# References:
# - https://pypi.org/project/s2cell/
# - https://s2geometry.io/

class S2Geometry
  class Error < StandardError; end

  class << self
    # Convert an S2 Cell ID (as hex string or integer) to lat/lng
    # Returns [latitude, longitude] in degrees, or nil if invalid
    def cell_id_to_lat_lng(cell_id)
      # Convert hex string to integer if needed
      cell_id = cell_id.to_i(16) if cell_id.is_a?(String) && cell_id.start_with?("0x")
      cell_id = cell_id.to_i if cell_id.is_a?(String)

      return nil if cell_id.zero?

      # Shell out to Python s2cell library for accurate decoding
      python_path = python_executable
      result = `#{python_path} -c "import s2cell; print(','.join(map(str, s2cell.cell_id_to_lat_lon(#{cell_id}))))" 2>/dev/null`.strip

      return nil if result.empty?

      lat, lng = result.split(",").map(&:to_f)
      [lat.round(7), lng.round(7)]
    rescue => e
      Rails.logger.warn("S2 cell decoding failed for #{cell_id}: #{e.message}")
      nil
    end

    # Extract coordinates from a Google Maps URL
    # Returns [latitude, longitude] or nil if not found
    def extract_from_google_maps_url(url)
      return nil unless url

      # Try to extract coordinates directly from URL first (format: @lat,lng,zoom)
      if match = url.match(/@(-?\d+\.?\d*),(-?\d+\.?\d*)/)
        lat = match[1].to_f
        lng = match[2].to_f
        return [lat, lng] if lat.abs <= 90 && lng.abs <= 180
      end

      # Try query parameter format (?q=lat,lng)
      if match = url.match(/[?&]q=(-?\d+\.?\d*),(-?\d+\.?\d*)/)
        lat = match[1].to_f
        lng = match[2].to_f
        return [lat, lng] if lat.abs <= 90 && lng.abs <= 180
      end

      # Try to extract S2 cell ID from the URL (format: 1s0x{cell_id}:0x{place_id})
      if match = url.match(/1s(0x[a-f0-9]+):0x[a-f0-9]+/i)
        cell_id = match[1]
        coords = cell_id_to_lat_lng(cell_id)
        return coords if coords
      end

      nil
    end

    private

    def python_executable
      @python_executable ||= begin
        venv_path = Rails.root.join(".venv", "bin", "python3")
        venv_path.exist? ? venv_path.to_s : "python3"
      end
    end
  end
end
