require "csv"

class TakeoutImportService
  KNOWN_JSON_FILES = {
    "Saved Places.json" => "starred",
    "Want to go.json" => "want_to_go",
    "Labeled places.json" => "labeled"
  }.freeze

  KNOWN_CSV_FILES = {
    "Favorite places.csv" => "favorite",
    "Want to go.csv" => "want_to_go"
  }.freeze

  def initialize(user, import)
    @user = user
    @import = import
    @errors = []
  end

  def call(uploaded_files)
    @import.update!(status: "processing", total_files: uploaded_files.count)

    uploaded_files.each_with_index do |file, index|
      process_file(file)
      @import.update!(processed_files: index + 1)
    end

    @import.update!(
      status: "completed",
      error_messages: @errors.any? ? @errors.join("\n") : nil
    )

    @import
  rescue StandardError => e
    @import.update!(status: "failed", error_messages: e.message)
    raise
  end

  private

  def process_file(file)
    filename = file.original_filename
    extension = File.extname(filename).downcase

    case extension
    when ".json"
      process_json_file(file, filename)
    when ".csv"
      process_csv_file(file, filename)
    else
      @errors << "Unsupported file type: #{filename}"
    end
  rescue StandardError => e
    @errors << "Error processing #{filename}: #{e.message}"
  end

  def process_json_file(file, filename)
    content = JSON.parse(file.read)
    source_type = KNOWN_JSON_FILES[filename] || "custom"
    list_name = filename.sub(/\.json$/i, "")

    list = find_or_create_list(list_name, source_type)
    import_features(list, content["features"] || [])
  rescue JSON::ParserError => e
    @errors << "Failed to parse #{filename}: #{e.message}"
  end

  def process_csv_file(file, filename)
    content = file.read.force_encoding("UTF-8")
    source_type = KNOWN_CSV_FILES[filename] || "custom"
    list_name = filename.sub(/\.csv$/i, "")

    list = find_or_create_list(list_name, source_type)
    stats = import_csv_rows(list, content)

    if stats[:imported] == 0 && stats[:skipped_non_maps] > 0
      @errors << "#{filename}: Skipped #{stats[:skipped_non_maps]} non-Maps links (this file contains web bookmarks, not map places)"
      list.destroy if list.places.empty?
    end
  end

  def find_or_create_list(name, source_type)
    @user.lists.find_or_create_by!(name: name) do |list|
      list.source_type = source_type
    end
  end

  def import_features(list, features)
    features.each do |feature|
      props = feature["properties"] || {}
      location = props["location"] || {}
      geometry = feature["geometry"] || {}
      coords = geometry["coordinates"] || []

      # Google uses [lng, lat] format
      longitude = coords[0]
      latitude = coords[1]

      # Find existing place by google_maps_url or create new
      google_maps_url = props["google_maps_url"]

      place = if google_maps_url.present?
        list.places.find_or_initialize_by(google_maps_url: google_maps_url)
      else
        list.places.build
      end

      place.assign_attributes(
        title: location["name"].presence || "Unnamed Place",
        note: props["comment"],
        address: location["address"],
        latitude: latitude,
        longitude: longitude,
        google_place_id: extract_place_id(google_maps_url)
      )

      if place.new_record?
        place.save!
        @import.increment!(:imported_places)
      elsif place.changed?
        place.save!
      end

      @import.increment!(:total_places)
    end
  end

  def import_csv_rows(list, content)
    csv = CSV.parse(content, headers: true)
    stats = { imported: 0, skipped_non_maps: 0, geocoded: 0 }
    places_to_geocode = []

    csv.each do |row|
      title = row["Title"]
      google_maps_url = row["URL"]

      next if title.blank?

      if google_maps_url.present? && !google_maps_url.include?("google.com/maps")
        stats[:skipped_non_maps] += 1
        next
      end

      place = if google_maps_url.present?
        list.places.find_or_initialize_by(google_maps_url: google_maps_url)
      else
        list.places.build
      end

      place.assign_attributes(
        title: title,
        note: row["Note"].presence || row["Comment"].presence,
        google_place_id: extract_place_id(google_maps_url)
      )

      if place.new_record?
        place.save!
        @import.increment!(:imported_places)
        stats[:imported] += 1
        places_to_geocode << place if place.google_maps_url.present? && !place.coordinates?
      elsif place.changed?
        place.save!
        places_to_geocode << place if place.google_maps_url.present? && !place.coordinates?
      end

      @import.increment!(:total_places)
    end

    # Geocode places that have Google Maps URLs but no coordinates
    geocode_places(places_to_geocode, stats)

    stats
  end

  def geocode_places(places, stats)
    return if places.empty?

    begin
      geocoder = GeocodingService.new
      places.each do |place|
        if geocoder.geocode_place(place)
          stats[:geocoded] += 1
        end
      end
    rescue GeocodingService::Error => e
      @errors << "Geocoding unavailable: #{e.message}"
    end
  end

  def extract_place_id(url)
    return nil unless url

    if url.include?("cid=")
      url.match(/cid=(\d+)/)[1]
    elsif url.include?("/place/")
      url.match(%r{place/([^/]+)})[1]
    end
  rescue StandardError
    nil
  end
end
