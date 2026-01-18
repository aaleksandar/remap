namespace :geocode do
  desc "Extract coordinates for places missing them using S2 Geometry (free, no API needed)"
  task places: :environment do
    places = Place.where(latitude: nil).where.not(google_maps_url: nil)
    total = places.count
    puts "Found #{total} places to geocode"

    if total == 0
      puts "Nothing to do!"
      exit 0
    end

    geocoded = 0
    failed = 0
    batch_size = 500

    # Process in batches for efficient S2 decoding
    places.find_in_batches(batch_size: batch_size).with_index do |batch, batch_index|
      # Batch decode all URLs at once
      urls = batch.map(&:google_maps_url)
      coords_by_url = S2Geometry.batch_extract_from_urls(urls)

      batch.each do |place|
        coords = coords_by_url[place.google_maps_url]

        if coords
          place.update!(latitude: coords[0], longitude: coords[1])
          geocoded += 1
          print "."
        else
          failed += 1
          print "x"
        end
      end

      processed = (batch_index + 1) * batch_size
      processed = [processed, total].min
      puts " [#{processed}/#{total}] (geocoded: #{geocoded}, failed: #{failed})"
    end

    puts
    puts "Done! Geocoded: #{geocoded}, Failed: #{failed}"
  end
end
