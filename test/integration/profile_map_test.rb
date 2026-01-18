require "test_helper"

class ProfileMapTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    @favorites_list = lists(:favorites)
    @want_to_go_list = lists(:want_to_go)
    @private_list = lists(:private_list)

    # Places in visible lists
    @coffee_shop = places(:coffee_shop)
    @restaurant = places(:restaurant)
    @park = places(:park)

    # Places in hidden list
    @secret_spot = places(:secret_spot)
    @private_cafe = places(:private_cafe)
  end

  # === Visible Places on Map ===

  test "profile page shows places from visible lists in map data" do
    get profile_path(@user.username)
    assert_response :success

    # Parse the lists JSON from the page
    lists_json = extract_lists_json_from_response

    # Should have 2 visible lists
    assert_equal 2, lists_json.length

    # Find the favorites list
    favorites_data = lists_json.find { |l| l["name"] == "Favorite places" }
    assert_not_nil favorites_data

    # Should contain the coffee shop and restaurant
    place_titles = favorites_data["places"].map { |p| p["title"] }
    assert_includes place_titles, "Best Coffee Shop"
    assert_includes place_titles, "Great Restaurant"

    # Verify coordinates are present
    coffee_data = favorites_data["places"].find { |p| p["title"] == "Best Coffee Shop" }
    assert_in_delta 37.7749, coffee_data["latitude"].to_f, 0.0001
    assert_in_delta(-122.4194, coffee_data["longitude"].to_f, 0.0001)
  end

  test "profile page shows places from multiple visible lists" do
    get profile_path(@user.username)
    assert_response :success

    lists_json = extract_lists_json_from_response

    # Both visible lists should be present
    list_names = lists_json.map { |l| l["name"] }
    assert_includes list_names, "Favorite places"
    assert_includes list_names, "Want to go"

    # Want to go list should have the park
    want_to_go_data = lists_json.find { |l| l["name"] == "Want to go" }
    place_titles = want_to_go_data["places"].map { |p| p["title"] }
    assert_includes place_titles, "Central Park"
  end

  # === Hidden Places Not on Map ===

  test "profile page does not show hidden lists in map data" do
    get profile_path(@user.username)
    assert_response :success

    lists_json = extract_lists_json_from_response

    # Private list should NOT be in the JSON
    list_names = lists_json.map { |l| l["name"] }
    assert_not_includes list_names, "Private List"
  end

  test "profile page does not show places from hidden lists" do
    get profile_path(@user.username)
    assert_response :success

    lists_json = extract_lists_json_from_response

    # Collect all place titles from all lists
    all_place_titles = lists_json.flat_map { |l| l["places"].map { |p| p["title"] } }

    # Places from hidden list should NOT appear
    assert_not_includes all_place_titles, "Secret Spot"
    assert_not_includes all_place_titles, "Private Cafe"
  end

  test "hidden list places are not exposed even when directly accessing profile" do
    # Even if someone knows the username, hidden places should not be visible
    get profile_path(@user.username)
    assert_response :success

    # The response body should not contain hidden place data
    assert_no_match(/Secret Spot/, response.body)
    assert_no_match(/Private Cafe/, response.body)
    assert_no_match(/34\.0522/, response.body)  # Hidden place latitude
  end

  # === List Toggle Chips ===

  test "profile page shows toggle chips only for visible lists" do
    get profile_path(@user.username)
    assert_response :success

    # Should show chips for visible lists
    assert_select "button.list-chip", 2  # Only 2 visible lists

    # Check visible list names appear
    assert_select "button.list-chip span", text: "Favorite places"
    assert_select "button.list-chip span", text: "Want to go"
  end

  test "profile page does not show toggle chip for hidden lists" do
    get profile_path(@user.username)
    assert_response :success

    # Private List chip should not exist
    assert_select "button.list-chip span", text: "Private List", count: 0
  end

  # === Focused List View ===

  test "focused list URL shows only that list as active" do
    get profile_list_path(@user.username, @favorites_list.slug)
    assert_response :success

    # Check the focused list value is set
    assert_select "[data-profile-map-focused-list-value='#{@favorites_list.id}']"
  end

  test "focused list URL still includes all visible lists in data" do
    get profile_list_path(@user.username, @favorites_list.slug)
    assert_response :success

    lists_json = extract_lists_json_from_response

    # Should still have both visible lists in the data
    assert_equal 2, lists_json.length
  end

  test "cannot focus on a hidden list via URL" do
    # Attempting to access a hidden list should return 404
    get profile_list_path(@user.username, @private_list.slug)
    assert_response :not_found
  end

  # === Map Data Structure ===

  test "map data includes required fields for each place" do
    get profile_path(@user.username)
    assert_response :success

    lists_json = extract_lists_json_from_response
    place = lists_json.first["places"].first

    # Verify all required map fields are present
    assert place.key?("id")
    assert place.key?("title")
    assert place.key?("address")
    assert place.key?("latitude")
    assert place.key?("longitude")
    assert place.key?("google_maps_link")
  end

  test "map data includes list metadata" do
    get profile_path(@user.username)
    assert_response :success

    lists_json = extract_lists_json_from_response
    list = lists_json.first

    # Verify list metadata is present
    assert list.key?("id")
    assert list.key?("name")
    assert list.key?("slug")
    assert list.key?("icon")
    assert list.key?("color")
    assert list.key?("places")
  end

  # === Places Without Coordinates ===

  test "places without coordinates are excluded from map data" do
    # Create a place without coordinates (simulates failed geocoding)
    list = @user.lists.create!(name: "No Coords List", slug: "no-coords", source_type: "custom", public: true)
    place_with_coords = list.places.create!(
      title: "Has Coordinates",
      latitude: 37.7749,
      longitude: -122.4194,
      google_maps_url: "https://www.google.com/maps/place/Test"
    )
    place_without_coords = list.places.create!(
      title: "No Coordinates",
      latitude: nil,
      longitude: nil,
      google_maps_url: "https://www.google.com/maps/place/Other"
    )

    get profile_path(@user.username)
    assert_response :success

    lists_json = extract_lists_json_from_response
    no_coords_list = lists_json.find { |l| l["name"] == "No Coords List" }

    assert_not_nil no_coords_list

    # Only the place WITH coordinates should be in the map data
    place_titles = no_coords_list["places"].map { |p| p["title"] }
    assert_includes place_titles, "Has Coordinates"
    assert_not_includes place_titles, "No Coordinates"
  end

  test "list with only coordinateless places shows empty in map data" do
    # This simulates an imported list where geocoding completely failed
    list = @user.lists.create!(name: "Failed Geocoding", slug: "failed-geo", source_type: "custom", public: true)
    list.places.create!(
      title: "Place 1",
      latitude: nil,
      longitude: nil,
      google_maps_url: "https://www.google.com/maps/place/Place1"
    )
    list.places.create!(
      title: "Place 2",
      latitude: nil,
      longitude: nil,
      google_maps_url: "https://www.google.com/maps/place/Place2"
    )

    get profile_path(@user.username)
    assert_response :success

    lists_json = extract_lists_json_from_response
    failed_list = lists_json.find { |l| l["name"] == "Failed Geocoding" }

    assert_not_nil failed_list
    # Should have no places since none have coordinates
    assert_equal 0, failed_list["places"].count
  end

  # === Visibility Toggle ===

  test "toggling list to hidden removes it from public profile" do
    sign_in(@user)

    # Initially visible
    get profile_path(@user.username)
    lists_json = extract_lists_json_from_response
    assert_equal 2, lists_json.length

    # Toggle the want_to_go list to hidden
    patch toggle_visibility_list_path(@want_to_go_list)

    # Now only 1 list should be visible
    get profile_path(@user.username)
    lists_json = extract_lists_json_from_response
    assert_equal 1, lists_json.length

    list_names = lists_json.map { |l| l["name"] }
    assert_not_includes list_names, "Want to go"
  end

  test "toggling list to visible adds it to public profile" do
    sign_in(@user)

    # Toggle the private list to visible
    patch toggle_visibility_list_path(@private_list)

    # Now should have 3 visible lists
    get profile_path(@user.username)
    lists_json = extract_lists_json_from_response
    assert_equal 3, lists_json.length

    list_names = lists_json.map { |l| l["name"] }
    assert_includes list_names, "Private List"

    # And the previously hidden places should now appear
    all_place_titles = lists_json.flat_map { |l| l["places"].map { |p| p["title"] } }
    assert_includes all_place_titles, "Secret Spot"
    assert_includes all_place_titles, "Private Cafe"
  end

  private

  def extract_lists_json_from_response
    # Extract the JSON from data-profile-map-lists-value attribute
    match = response.body.match(/data-profile-map-lists-value="([^"]*)"/)
    assert match, "Could not find lists JSON in response"

    # Decode HTML entities and parse JSON
    json_string = CGI.unescapeHTML(match[1])
    JSON.parse(json_string)
  end
end
