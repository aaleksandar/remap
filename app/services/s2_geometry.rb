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
      cell_id = normalize_cell_id(cell_id)
      return nil if cell_id.nil? || cell_id.zero?

      result = batch_decode([cell_id])
      result[cell_id]
    end

    # Batch convert multiple S2 Cell IDs to lat/lng
    # Returns a hash of { cell_id => [lat, lng] } or { cell_id => nil } for failures
    def batch_cell_ids_to_lat_lng(cell_ids)
      normalized = cell_ids.map { |id| normalize_cell_id(id) }.compact.reject(&:zero?)
      return {} if normalized.empty?

      batch_decode(normalized)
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

      # Try search path format (/search/lat,lng) - used for dropped pins
      if match = url.match(%r{/search/(-?\d+\.?\d*),(-?\d+\.?\d*)})
        lat = match[1].to_f
        lng = match[2].to_f
        return [lat, lng] if lat.abs <= 90 && lng.abs <= 180
      end

      # Try to extract S2 cell ID from the URL (format: !1s0x{cell_id}:0x{place_id} or 1s0x...)
      if match = url.match(/!?1s(0x[a-f0-9]+):0x[a-f0-9]+/i)
        cell_id = match[1]
        coords = cell_id_to_lat_lng(cell_id)
        return coords if coords
      end

      nil
    end

    # Extract S2 cell ID from URL without decoding (for batch processing)
    def extract_cell_id_from_url(url)
      return nil unless url

      # Check if URL has embedded coordinates first
      if url.match?(/@(-?\d+\.?\d*),(-?\d+\.?\d*)/) ||
         url.match?(/[?&]q=(-?\d+\.?\d*),(-?\d+\.?\d*)/) ||
         url.match?(%r{/search/(-?\d+\.?\d*),(-?\d+\.?\d*)})
        return nil # No cell ID needed, coordinates are in URL
      end

      if match = url.match(/!?1s(0x[a-f0-9]+):0x[a-f0-9]+/i)
        normalize_cell_id(match[1])
      end
    end

    # Batch extract coordinates from multiple URLs
    # Returns a hash of { url => [lat, lng] } or { url => nil }
    def batch_extract_from_urls(urls)
      results = {}
      cell_id_to_urls = {}

      urls.each do |url|
        next unless url

        # Try direct coordinate extraction first
        if match = url.match(/@(-?\d+\.?\d*),(-?\d+\.?\d*)/)
          lat, lng = match[1].to_f, match[2].to_f
          if lat.abs <= 90 && lng.abs <= 180
            results[url] = [lat, lng]
            next
          end
        end

        if match = url.match(/[?&]q=(-?\d+\.?\d*),(-?\d+\.?\d*)/)
          lat, lng = match[1].to_f, match[2].to_f
          if lat.abs <= 90 && lng.abs <= 180
            results[url] = [lat, lng]
            next
          end
        end

        # Try search path format (/search/lat,lng) - used for dropped pins
        if match = url.match(%r{/search/(-?\d+\.?\d*),(-?\d+\.?\d*)})
          lat, lng = match[1].to_f, match[2].to_f
          if lat.abs <= 90 && lng.abs <= 180
            results[url] = [lat, lng]
            next
          end
        end

        # Extract cell ID for batch decoding
        if match = url.match(/!?1s(0x[a-f0-9]+):0x[a-f0-9]+/i)
          cell_id = normalize_cell_id(match[1])
          if cell_id && !cell_id.zero?
            cell_id_to_urls[cell_id] ||= []
            cell_id_to_urls[cell_id] << url
          else
            results[url] = nil
          end
        else
          results[url] = nil
        end
      end

      # Batch decode all cell IDs at once
      if cell_id_to_urls.any?
        decoded = batch_decode(cell_id_to_urls.keys)
        cell_id_to_urls.each do |cell_id, urls_for_cell|
          urls_for_cell.each { |url| results[url] = decoded[cell_id] }
        end
      end

      results
    end

    private

    def normalize_cell_id(cell_id)
      return nil if cell_id.nil?
      cell_id = cell_id.to_i(16) if cell_id.is_a?(String) && cell_id.start_with?("0x")
      cell_id = cell_id.to_i if cell_id.is_a?(String)
      cell_id
    end

    def batch_decode(cell_ids)
      return {} if cell_ids.empty?

      # Write cell IDs to a temp approach using stdin to avoid shell escaping issues
      cell_ids_str = cell_ids.join("\n")

      python_script = <<~'PYTHON'
        import s2cell
        import sys
        for line in sys.stdin:
            cid = int(line.strip())
            try:
                lat, lon = s2cell.cell_id_to_lat_lon(cid)
                print(str(cid) + "," + str(lat) + "," + str(lon))
            except:
                print(str(cid) + ",,")
      PYTHON

      result = IO.popen([python_executable, "-c", python_script], "r+") do |io|
        io.write(cell_ids_str)
        io.close_write
        io.read
      end

      results = {}
      result.each_line do |line|
        parts = line.strip.split(",")
        cell_id = parts[0].to_i
        if parts[1].to_s.empty? || parts[2].to_s.empty?
          results[cell_id] = nil
        else
          results[cell_id] = [parts[1].to_f.round(7), parts[2].to_f.round(7)]
        end
      end

      results
    rescue => e
      Rails.logger.warn("S2 batch decoding failed: #{e.message}")
      cell_ids.index_with { nil }
    end

    def python_executable
      @python_executable ||= begin
        venv_path = Rails.root.join(".venv", "bin", "python3")
        venv_path.exist? ? venv_path.to_s : "python3"
      end
    end
  end
end
