namespace :geocode do
  desc "Geocode places missing coordinates (requires Google API key in credentials)"
  task places: :environment do
    begin
      service = GeocodingService.new
    rescue GeocodingService::Error => e
      puts "Error: #{e.message}"
      puts "Add your Google API key to credentials: rails credentials:edit"
      puts "  google:"
      puts "    api_key: YOUR_API_KEY"
      exit 1
    end

    total = Place.where(latitude: nil).where.not(google_maps_url: nil).count
    puts "Found #{total} places to geocode"

    if total == 0
      puts "Nothing to do!"
      exit 0
    end

    geocoded = 0
    failed = 0

    Place.where(latitude: nil).where.not(google_maps_url: nil).find_each.with_index do |place, index|
      if service.geocode_place(place)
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

      # Rate limit
      sleep(0.05)
    end

    puts
    puts "Done! Geocoded: #{geocoded}, Failed: #{failed}"
  end
end
