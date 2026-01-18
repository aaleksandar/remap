namespace :geocode do
  desc "Refine approximate coordinates using OpenStreetMap (for CSV-imported places)"
  task refine: :environment do
    # Find places that likely have S2-decoded coordinates (from CSV imports)
    # These have coordinates but their URLs contain S2 cell IDs (not direct coords)
    places = Place.joins(:list)
                  .where.not(latitude: nil)
                  .where("google_maps_url LIKE ?", "%/data=%")
                  .where("google_maps_url NOT LIKE ?", "%/search/%")

    total = places.count
    puts "Found #{total} places with S2-decoded coordinates to refine"
    puts "This will take approximately #{(total * 1.1 / 60).ceil} minutes (rate limited to 1 req/sec)"
    puts ""

    if total == 0
      puts "Nothing to do!"
      exit 0
    end

    print "Continue? (y/n): "
    answer = $stdin.gets&.strip&.downcase
    unless answer == "y"
      puts "Aborted."
      exit 0
    end

    puts ""
    refined = 0
    not_found = 0
    unchanged = 0

    places.find_each.with_index do |place, index|
      coords = OsmGeocoder.geocode(
        place.title,
        approx_lat: place.latitude,
        approx_lng: place.longitude
      )

      if coords
        old_lat, old_lng = place.latitude, place.longitude
        new_lat, new_lng = coords

        # Calculate distance moved (rough approximation)
        distance_km = Math.sqrt(
          ((new_lat - old_lat) * 111) ** 2 +
          ((new_lng - old_lng) * 111 * Math.cos(old_lat * Math::PI / 180)) ** 2
        )

        if distance_km > 0.01 # Moved more than 10 meters
          place.update!(latitude: new_lat, longitude: new_lng)
          refined += 1
          puts "[#{index + 1}/#{total}] #{place.title}: moved #{distance_km.round(2)}km"
        else
          unchanged += 1
          print "."
        end
      else
        not_found += 1
        print "x"
      end

      # Progress update every 50
      if (index + 1) % 50 == 0 && (coords.nil? || unchanged > 0)
        puts " [#{index + 1}/#{total}]"
      end

      # Rate limit
      sleep(1.1) if index < total - 1
    end

    puts ""
    puts ""
    puts "Done!"
    puts "  Refined: #{refined} places"
    puts "  Unchanged: #{unchanged} places (already accurate)"
    puts "  Not found in OSM: #{not_found} places"
  end
end
