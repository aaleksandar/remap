namespace :geocode do
  desc "Extract coordinates for places missing them using S2 Geometry (free, no API needed)"
  task places: :environment do
    total = Place.where(latitude: nil).where.not(google_maps_url: nil).count
    puts "Found #{total} places to geocode"

    if total == 0
      puts "Nothing to do!"
      exit 0
    end

    geocoded = 0
    failed = 0

    Place.where(latitude: nil).where.not(google_maps_url: nil).find_each.with_index do |place, index|
      coords = S2Geometry.extract_from_google_maps_url(place.google_maps_url)

      if coords
        place.update!(latitude: coords[0], longitude: coords[1])
        geocoded += 1
        print "."
      else
        failed += 1
        print "x"
      end

      # Progress update every 100
      if (index + 1) % 100 == 0
        puts " [#{index + 1}/#{total}] (geocoded: #{geocoded}, failed: #{failed})"
      end
    end

    puts
    puts "Done! Geocoded: #{geocoded}, Failed: #{failed}"
  end
end
