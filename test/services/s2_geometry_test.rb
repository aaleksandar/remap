require "test_helper"

class S2GeometryTest < ActiveSupport::TestCase
  # === URL with @lat,lng format ===

  test "extracts coordinates from URL with @ format" do
    url = "https://www.google.com/maps/place/Coffee+Shop/@37.7749,-122.4194,15z"
    coords = S2Geometry.extract_from_google_maps_url(url)

    assert_not_nil coords
    assert_equal 37.7749, coords[0]
    assert_equal(-122.4194, coords[1])
  end

  test "extracts coordinates from URL with @ format and extra parameters" do
    url = "https://www.google.com/maps/place/Restaurant/@40.7128,-74.006,17z/data=!3m1!4b1"
    coords = S2Geometry.extract_from_google_maps_url(url)

    assert_not_nil coords
    assert_in_delta 40.7128, coords[0], 0.0001
    assert_in_delta(-74.006, coords[1], 0.0001)
  end

  # === URL with ?q= format ===

  test "extracts coordinates from URL with q parameter" do
    url = "https://www.google.com/maps?q=51.5074,-0.1278"
    coords = S2Geometry.extract_from_google_maps_url(url)

    assert_not_nil coords
    assert_in_delta 51.5074, coords[0], 0.0001
    assert_in_delta(-0.1278, coords[1], 0.0001)
  end

  # === S2 Cell ID format ===

  test "extracts coordinates from URL with S2 cell ID" do
    # This URL contains an S2 cell ID (0x85d1ff1669347f09)
    url = "https://www.google.com/maps/place/Starbucks/data=!4m2!3m1!1s0x85d1ff1669347f09:0x13b993f9b85bb22d"
    coords = S2Geometry.extract_from_google_maps_url(url)

    assert_not_nil coords
    # Coordinates for Mexico City area
    assert_in_delta 19.4064, coords[0], 0.01
    assert_in_delta(-99.1611, coords[1], 0.01)
  end

  test "decodes S2 cell ID from hex string" do
    coords = S2Geometry.cell_id_to_lat_lng("0x85d1ff1669347f09")

    assert_not_nil coords
    assert_in_delta 19.4064, coords[0], 0.01
    assert_in_delta(-99.1611, coords[1], 0.01)
  end

  test "decodes S2 cell ID from integer" do
    # 0x85d1ff1669347f09 = 9642768748896354057
    coords = S2Geometry.cell_id_to_lat_lng(9642768748896354057)

    assert_not_nil coords
    assert_in_delta 19.4064, coords[0], 0.01
    assert_in_delta(-99.1611, coords[1], 0.01)
  end

  # === Edge cases ===

  test "returns nil for nil URL" do
    assert_nil S2Geometry.extract_from_google_maps_url(nil)
  end

  test "returns nil for URL without coordinates" do
    url = "https://www.google.com/maps/place/Coffee+Shop"
    assert_nil S2Geometry.extract_from_google_maps_url(url)
  end

  test "returns nil for invalid coordinates" do
    # Latitude > 90
    url = "https://www.google.com/maps/place/Test/@100.0,50.0,15z"
    assert_nil S2Geometry.extract_from_google_maps_url(url)
  end

  test "returns nil for zero cell ID" do
    assert_nil S2Geometry.cell_id_to_lat_lng(0)
  end

  test "handles non-Google Maps URLs gracefully" do
    url = "https://example.com/some/path"
    assert_nil S2Geometry.extract_from_google_maps_url(url)
  end

  # === Typical Google Takeout URL formats ===

  test "extracts coordinates from typical takeout URL" do
    # URLs from Google Takeout often have this format
    url = "https://www.google.com/maps/place//data=!4m2!3m1!1s0x89c259af18aac7ad:0x8f45eef7f4ed7c01"
    coords = S2Geometry.extract_from_google_maps_url(url)

    assert_not_nil coords
    # Should be somewhere in New York area
    assert_in_delta 40.7, coords[0], 1.0
    assert_in_delta(-74.0, coords[1], 1.0)
  end
end
