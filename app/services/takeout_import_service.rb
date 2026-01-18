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

  # How often to update progress in DB (every N rows)
  PROGRESS_UPDATE_INTERVAL = 25

  def initialize(user, import)
    @user = user
    @import = import
    @errors = []
    @total_rows_processed = 0
  end

  def call(uploaded_files)
    # Count total rows upfront for accurate progress
    total_rows = count_total_rows(uploaded_files)

    @import.update!(
      status: "processing",
      total_files: uploaded_files.count,
      total_rows: total_rows,
      processed_rows: 0
    )

    uploaded_files.each_with_index do |file, index|
      @import.update!(current_file: file.original_filename, processed_files: index)
      process_file(file)
      @import.update!(processed_files: index + 1)
    end

    @import.update!(
      status: "completed",
      current_file: nil,
      processed_rows: total_rows,
      error_messages: @errors.any? ? @errors.join("\n") : nil
    )

    @import
  rescue StandardError => e
    @import.update!(status: "failed", error_messages: e.message)
    raise
  end

  private

  def count_total_rows(files)
    total = 0
    files.each do |file|
      content = file.read
      file.rewind if file.respond_to?(:rewind)

      extension = File.extname(file.original_filename).downcase
      case extension
      when ".csv"
        # Count CSV rows (excluding header)
        total += content.lines.count - 1
      when ".json"
        # Count features in JSON
        begin
          data = JSON.parse(content)
          total += (data["features"] || []).count
        rescue JSON::ParserError
          # Will be handled during actual processing
        end
      end
    end
    [total, 1].max # At least 1 to avoid division by zero
  end

  def increment_progress
    @total_rows_processed += 1
    if (@total_rows_processed % PROGRESS_UPDATE_INTERVAL).zero?
      @import.update!(processed_rows: @total_rows_processed)
    end
  end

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
    features.each_with_index do |feature, index|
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
      increment_progress

      # Ensure final progress update for last item
      if index == features.length - 1
        @import.update!(processed_rows: @total_rows_processed)
      end
    rescue StandardError => e
      @errors << "Error importing place '#{location["name"]}': #{e.message}"
      increment_progress
    end
  end

  def import_csv_rows(list, content)
    csv = CSV.parse(content, headers: true)
    stats = { imported: 0, skipped_non_maps: 0, geocoded: 0 }

    # First pass: collect all valid rows and URLs for batch processing
    valid_rows = []
    urls_to_decode = []

    csv.each do |row|
      title = row["Title"]
      google_maps_url = row["URL"]

      if title.blank?
        increment_progress
        next
      end

      if google_maps_url.present? && !google_maps_url.include?("google.com/maps")
        stats[:skipped_non_maps] += 1
        increment_progress
        next
      end

      valid_rows << row
      urls_to_decode << google_maps_url if google_maps_url.present?
    end

    # Batch decode all URLs at once (single Python call - much faster!)
    coords_by_url = S2Geometry.batch_extract_from_urls(urls_to_decode)

    # Second pass: create places with decoded coordinates
    valid_rows.each do |row|
      title = row["Title"]
      google_maps_url = row["URL"]

      place = if google_maps_url.present?
        list.places.find_or_initialize_by(google_maps_url: google_maps_url)
      else
        list.places.build
      end

      coords = coords_by_url[google_maps_url]

      place.assign_attributes(
        title: title,
        note: row["Note"].presence || row["Comment"].presence,
        latitude: coords&.first,
        longitude: coords&.last,
        google_place_id: extract_place_id(google_maps_url)
      )

      if place.new_record?
        place.save!
        @import.increment!(:imported_places)
        stats[:imported] += 1
        stats[:geocoded] += 1 if coords.present?
      elsif place.changed?
        place.save!
        stats[:geocoded] += 1 if coords.present? && place.coordinates?
      end

      @import.increment!(:total_places)
      increment_progress
    rescue StandardError => e
      @errors << "Error importing place '#{title}': #{e.message}"
      increment_progress
    end

    # Ensure final progress update
    @import.update!(processed_rows: @total_rows_processed)

    stats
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
